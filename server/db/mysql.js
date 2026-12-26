import { randomBytes } from 'node:crypto';
import { generateDocNumber, getDb, setDbState } from './store.js';
import {
  pool,
  assertDatabaseSchema,
  checkDatabaseHealth,
  closeMySqlPool,
  withTransaction,
} from './pool.js';
import { BUSINESS_COLLECTIONS, getDefaultBranchId, normalizeBusinessState } from '../lib/bookScope.js';
import { getRequestScope } from '../lib/requestScope.js';
import { normalizeVehicleCondition, normalizeVehicleLoanState } from '../lib/vehicleLoan.js';

const collectionTables = {
  branches: 'branches',
  roles: 'roles',
  users: 'users',
  loginHistory: 'login_history',
  customers: 'customers',
  loans: 'loans',
  fixedDeposits: 'fd_accounts',
  seizures: 'seizing_records',
  receipts: 'receipts',
  vouchers: 'vouchers',
  ledgers: 'accounts',
  attendance: 'attendance',
  salarySlips: 'salary_slips',
  appReleases: 'app_releases',
  auditLogs: 'audit_logs',
  syncQueue: 'sync_queue',
};

const appDataCollections = [...new Set([
  ...BUSINESS_COLLECTIONS,
  'users', 'loginHistory',
  'locations', 'vehicleCatalog', 'agents', 'dealers', 'followups',
  'dayEndClosings', 'templates', 'blacklist', 'bounces', 'cashHandovers',
  'investors', 'backdatedApprovals', 'syncConflicts', 'routeStops',
  'company', 'settings', 'mobileAppConfig', 'meta',
])];

const clearOrder = [
  'app_data', 'sync_queue', 'audit_logs', 'app_releases', 'salary_slips',
  'attendance', 'vouchers', 'receipts', 'seizing_records', 'fd_accounts',
  'loan_schedules', 'vehicles', 'co_applicants', 'loans', 'customers',
  'login_history', 'users', 'permissions', 'roles', 'accounts',
  'ledger_groups', 'branches',
];

function clone(value) {
  return JSON.parse(JSON.stringify(value));
}

function parsePayload(value) {
  if (typeof value !== 'string') return value;
  return JSON.parse(value);
}

function json(value) {
  return JSON.stringify(value ?? null);
}

function groupId(name) {
  return `LG-${String(name || 'Other').toLowerCase().replace(/[^a-z0-9]+/g, '-')}`;
}

function buildUniqueVoucherNo(voucherBranchId) {
  const year = new Date().getFullYear();
  const branchToken = String(voucherBranchId || 'SHARED').replace(/[^a-zA-Z0-9-]/g, '').slice(0, 24) || 'SHARED';
  return `JV/${year}/${branchToken}/${Date.now()}-${randomBytes(8).toString('hex')}`;
}

// Keep the loan number API local to this module so mysql.js does not depend on
// a deployment's store.js re-export list. generateDocNumber is the established
// formatter; the loop protects against an existing loan number collision.
function generateUniqueLoanNumber(prefix = 'LN') {
  const db = getDb();
  const key = prefix === 'mortgage' ? 'mortgage_loan'
    : prefix === 'vehicle' ? 'vehicle_loan'
      : prefix;
  let loanNo;
  do {
    loanNo = generateDocNumber(key);
  } while ((db.loans || []).some((loan) => String(loan.loanNo) === String(loanNo)));
  return loanNo;
}

function appDataRows(db, resolveBranchId) {
  const rows = [];
  for (const collection of appDataCollections) {
    const value = db[collection];
    if (Array.isArray(value)) {
      rows.push([collection, '__collection__', null, 'shared', json({ isCollection: true })]);
      for (let index = 0; index < value.length; index += 1) {
        const record = value[index];
        const isBusinessRecord = BUSINESS_COLLECTIONS.includes(collection);
        const branchId = isBusinessRecord || record?.branchId ? resolveBranchId(record) : null;
        const bookType = isBusinessRecord ? (record?.bookType || 'accounted') : 'shared';
        rows.push([collection, String(record?.id || `row-${index}`), branchId, bookType, json(record)]);
      }
    } else {
      rows.push([collection, '__value__', null, 'shared', json(value)]);
    }
  }
  rows.push(['__meta__', 'initialized', null, 'shared', json({ initializedAt: new Date().toISOString() })]);
  return rows;
}

async function writeState(state) {
  const connection = await pool.getConnection();
  const branchIds = new Set((state.branches || []).map((branch) => String(branch.id)));
  const roleSlugs = new Set((state.roles || []).map((role) => String(role.slug)));
  const defaultBranchId = getDefaultBranchId(state);
  const branchOf = (record) => {
    const requested = record?.branchId == null ? '' : String(record.branchId).trim();
    if (requested && branchIds.has(requested)) return requested;
    if (defaultBranchId) return defaultBranchId;
    throw new Error('No active branch is available for this database write. Create the Udumalpet branch first.');
  };
  const recordBook = (record) => record.bookType === 'unaccounted' ? 'unaccounted' : 'accounted';
  const scopeKey = (record, id) => `${String(id)}|${String(record.branchId || '')}|${recordBook(record)}`;
  const customerScopeKeys = new Set((state.customers || []).map((customer) => scopeKey(customer, customer.id)));
  const loanScopeKeys = new Set((state.loans || []).map((loan) => scopeKey(loan, loan.id)));
  const hasScopedRecord = (keys, record, id) => keys.has(scopeKey(record, id));
  try {
    await connection.beginTransaction();
    for (const table of clearOrder) {
      await connection.execute(`DELETE FROM \`${table}\``);
    }

    for (const branch of state.branches || []) {
      await connection.execute(
        'INSERT INTO branches (id, code, name, status, payload) VALUES (?, ?, ?, ?, ?)',
        [String(branch.id), branch.code || null, branch.name || null, branch.status || 'active', json(branch)],
      );
    }

    for (const role of state.roles || []) {
      await connection.execute(
        'INSERT INTO roles (id, slug, name, payload) VALUES (?, ?, ?, ?)',
        [String(role.id || role.slug), String(role.slug), role.name || role.slug, json(role)],
      );
      for (const [moduleKey, permissions] of Object.entries(role.permissions || {})) {
        await connection.execute(
          'INSERT INTO permissions (role_slug, module_key, permission_json) VALUES (?, ?, ?)',
          [String(role.slug), moduleKey, json(permissions)],
        );
      }
    }

    for (const user of state.users || []) {
      await connection.execute(
        'INSERT INTO users (id, branch_id, role_slug, email, username, is_locked, payload) VALUES (?, ?, ?, ?, ?, ?, ?)',
        [
          String(user.id), branchOf(user), roleSlugs.has(String(user.roleSlug)) ? user.roleSlug : null, user.email || null,
          user.username || null, user.isLocked ? 1 : 0, json(user),
        ],
      );
    }

    for (const login of state.loginHistory || []) {
      await connection.execute(
        'INSERT INTO login_history (id, user_id, branch_id, logged_in_at, method, status, payload) VALUES (?, ?, ?, ?, ?, ?, ?)',
        [
          String(login.id), login.userId || null, branchOf(login), login.loggedInAt || null,
          login.method || null, login.status || null, json(login),
        ],
      );
    }
    for (const customer of state.customers || []) {
      await connection.execute(
        'INSERT INTO customers (id, branch_id, book_type, code, full_name, phone, payload) VALUES (?, ?, ?, ?, ?, ?, ?)',
        [String(customer.id), branchOf(customer), customer.bookType || 'accounted', customer.code || null, customer.fullName || null, customer.phone || null, json(customer)],
      );
    }

    for (const loan of state.loans || []) {
      await connection.execute(
        'INSERT INTO loans (id, branch_id, book_type, customer_id, loan_no, loan_type, status, principal_amount, payload) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          String(loan.id), branchOf(loan), recordBook(loan), hasScopedRecord(customerScopeKeys, loan, loan.customerId) ? loan.customerId : null, loan.loanNo || null,
          loan.loanType || null, loan.status || null, Number(loan.principalAmount) || 0, json(loan),
        ],
      );
    }

    for (const loan of state.loans || []) {
      if (loan.vehicle) {
        const vehicle = loan.vehicle;
        const condition = normalizeVehicleCondition(loan.vehicleCondition || vehicle.vehicleCondition) || 'NEW';
        const textField = (field) => vehicle[field] || null;
        const numericField = (field) => {
          const value = vehicle[field];
          return value === '' || value === undefined || value === null ? null : Number(value);
        };
        await connection.execute(
          `INSERT INTO vehicles (
            id, branch_id, book_type, loan_id, dealer_id, registration_no, vehicle_condition,
            proforma_invoice_no, ex_showroom_price, on_road_price, road_tax_reg_amount,
            down_payment, expected_delivery_date, previous_owner, rc_no, rc_date,
            mfg_year, odometer_km, market_valuation, ltv_pct, fc_expiry, permit_expiry,
            insurance_company, insurance_policy_no, insurance_start_date, insurance_expiry,
            insurance_collected, insurance_paid, hypothecation_status, noc_status,
            broker_payout, seller_payout, payload
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
          [
            `${loan.id}-vehicle`, branchOf(loan), recordBook(loan), String(loan.id),
            loan.dealerId || null, vehicle.regNo || null, condition,
            textField('proformaInvoiceNo'),
            numericField('exShowroomPrice'),
            numericField('onRoadPrice'),
            numericField('roadTaxRegAmount'),
            numericField('downPayment'),
            textField('expectedDeliveryDate'),
            textField('previousOwner'),
            textField('rcNo'),
            textField('rcDate'),
            numericField('mfgYear'),
            numericField('odometerKm'),
            numericField('marketValuation'),
            numericField('ltvPct'),
            textField('fcExpiry'),
            textField('permitExpiry'),
            vehicle.insuranceCompany || null,
            vehicle.insurancePolicyNo || null,
            vehicle.insuranceStartDate || null,
            vehicle.insuranceExpiry || null,
            Number(vehicle.insuranceCollected) || 0,
            Number(vehicle.insurancePaid) || 0,
            textField('hypothecationStatus'),
            textField('nocStatus'),
            numericField('brokerPayout'),
            numericField('sellerPayout'),
            json({ ...vehicle, vehicleCondition: condition }),
          ],
        );
      }
      if (loan.coApplicant?.name) {
        await connection.execute(
          'INSERT INTO co_applicants (id, branch_id, book_type, customer_id, loan_id, full_name, payload) VALUES (?, ?, ?, ?, ?, ?, ?)',
          [`${loan.id}-coapplicant`, branchOf(loan), recordBook(loan), hasScopedRecord(customerScopeKeys, loan, loan.customerId) ? loan.customerId : null, String(loan.id), loan.coApplicant.name || null, json(loan.coApplicant)],
        );
      }
      for (const [index, schedule] of (loan.schedule || []).entries()) {
        await connection.execute(
          'INSERT INTO loan_schedules (id, branch_id, book_type, loan_id, installment_no, due_date, status, payload) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
          [`${loan.id}-schedule-${schedule.installmentNo || index + 1}`, branchOf(loan), recordBook(loan), String(loan.id), schedule.installmentNo || index + 1, schedule.dueDate || null, schedule.status || null, json(schedule)],
        );
      }
    }

    for (const customer of state.customers || []) {
      if (customer.coApplicant?.name) {
        await connection.execute(
          'INSERT INTO co_applicants (id, branch_id, book_type, customer_id, loan_id, full_name, payload) VALUES (?, ?, ?, ?, ?, ?, ?)',
          [`${customer.id}-coapplicant`, branchOf(customer), recordBook(customer), String(customer.id), null, customer.coApplicant.name || null, json(customer.coApplicant)],
        );
      }
    }

    for (const fd of state.fixedDeposits || []) {
      await connection.execute(
        'INSERT INTO fd_accounts (id, branch_id, book_type, customer_id, fd_no, status, deposit_amount, payload) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        [String(fd.id), branchOf(fd), recordBook(fd), hasScopedRecord(customerScopeKeys, fd, fd.customerId) ? fd.customerId : null, fd.fdNo || null, fd.status || null, Number(fd.depositAmount) || 0, json(fd)],
      );
    }
    for (const seizure of state.seizures || []) {
      await connection.execute(
        'INSERT INTO seizing_records (id, branch_id, book_type, loan_id, memo_no, status, payload) VALUES (?, ?, ?, ?, ?, ?, ?)',
        [String(seizure.id), branchOf(seizure), recordBook(seizure), hasScopedRecord(loanScopeKeys, seizure, seizure.loanId) ? seizure.loanId : null, seizure.memoNo || null, seizure.status || null, json(seizure)],
      );
    }
    for (const receipt of state.receipts || []) {
      await connection.execute(
        'INSERT INTO receipts (id, branch_id, book_type, loan_id, customer_id, receipt_no, client_uuid, receipt_date, amount_received, payload) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          String(receipt.id), branchOf(receipt), recordBook(receipt), hasScopedRecord(loanScopeKeys, receipt, receipt.loanId) ? receipt.loanId : null,
          hasScopedRecord(customerScopeKeys, receipt, receipt.customerId) ? receipt.customerId : null,
          String(receipt.receiptNo ?? '').trim() || null, receipt.clientUuid || receipt.client_uuid || null,
          receipt.receiptDate || null, Number(receipt.amountReceived) || 0, json(receipt),
        ],
      );
    }

    const groups = new Map();
    for (const account of state.ledgers || []) {
      const name = account.group || 'Other';
      groups.set(groupId(name), name);
    }
    for (const [id, name] of groups.entries()) {
      await connection.execute(
        'INSERT INTO ledger_groups (id, name) VALUES (?, ?)',
        [id, name],
      );
    }
    const accountIds = new Map();
    const seenAccountKeys = new Set();
    for (const account of state.ledgers || []) {
      const branchId = branchOf(account);
      const bookType = recordBook(account);
      const name = String(account.name || '').trim();
      const key = `${branchId}|${bookType}|${name.toLowerCase()}`;
      if (!name) continue;
      if (seenAccountKeys.has(key)) {
        const canonical = accountIds.get(key);
        if (canonical) accountIds.set(`${branchId}|${bookType}|${name}`, canonical);
        continue;
      }
      seenAccountKeys.add(key);
      accountIds.set(key, String(account.id));
      accountIds.set(`${branchId}|${bookType}|${name}`, String(account.id));
      accountIds.set(`${branchId}|${bookType}|${name.toLowerCase()}`, String(account.id));
      await connection.execute(
        'INSERT INTO accounts (id, branch_id, book_type, code, name, ledger_group_id, balance, payload) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        [String(account.id), branchId, bookType, account.code || null, String(account.name), groupId(account.group), Number(account.balance) || 0, json(account)],
      );
    }

    const seenVoucherKeys = new Set();
    for (const voucher of state.vouchers || []) {
      const voucherBranchId = branchOf(voucher);
      const voucherBookType = recordBook(voucher);
      let voucherNo = String(voucher.voucherNo ?? voucher.voucher_no ?? '').trim() || null;

      if (!voucherNo) voucherNo = buildUniqueVoucherNo(voucherBranchId);
      let scopeVoucherKey = `${voucherBranchId}|${voucherBookType}|${voucherNo}`;
      while (seenVoucherKeys.has(scopeVoucherKey)) {
        voucherNo = buildUniqueVoucherNo(voucherBranchId);
        voucher.voucherNo = voucherNo;
        scopeVoucherKey = `${voucherBranchId}|${voucherBookType}|${voucherNo}`;
      }
      seenVoucherKeys.add(scopeVoucherKey);

      let attempt = 0;
      while (true) {
        try {
          await connection.execute(
            'INSERT INTO vouchers (id, branch_id, book_type, voucher_no, debit_account_id, credit_account_id, amount, payload) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
            [
              String(voucher.id), voucherBranchId, voucherBookType, voucherNo,
              accountIds.get(`${voucherBranchId}|${voucherBookType}|${String(voucher.debitLedger || '').trim()}`)
                || accountIds.get(`${voucherBranchId}|${voucherBookType}|${String(voucher.debitLedger || '').trim().toLowerCase()}`) || null,
              accountIds.get(`${voucherBranchId}|${voucherBookType}|${String(voucher.creditLedger || '').trim()}`)
                || accountIds.get(`${voucherBranchId}|${voucherBookType}|${String(voucher.creditLedger || '').trim().toLowerCase()}`) || null,
              Number(voucher.amount) || 0, json(voucher),
            ],
          );
          break;
        } catch (error) {
          const msg = String(error?.sqlMessage || error?.message || '');
          const isDup = error?.code === 'ER_DUP_ENTRY' || error?.errno === 1062;
          const isVoucherKeyConflict = isDup && (
            /voucher/i.test(msg) || /uq_/i.test(msg) || /key '.*voucher/i.test(msg)
          );
          if (!isVoucherKeyConflict || attempt >= 5) {
            if (isDup) {
              error.message = `Duplicate key in vouchers (${msg}) for voucher id=${voucher.id}, voucherNo=${voucherNo}`;
            }
            throw error;
          }
          attempt += 1;
          voucherNo = buildUniqueVoucherNo(voucherBranchId);
          voucher.voucherNo = voucherNo;
          scopeVoucherKey = `${voucherBranchId}|${voucherBookType}|${voucherNo}`;
          while (seenVoucherKeys.has(scopeVoucherKey)) {
            voucherNo = buildUniqueVoucherNo(voucherBranchId);
            voucher.voucherNo = voucherNo;
            scopeVoucherKey = `${voucherBranchId}|${voucherBookType}|${voucherNo}`;
          }
          seenVoucherKeys.add(scopeVoucherKey);
        }
      }
    }

    for (const record of state.attendance || []) {
      await connection.execute(
        'INSERT INTO attendance (id, branch_id, book_type, payload) VALUES (?, ?, ?, ?)',
        [String(record.id), branchOf(record), record.bookType || 'accounted', json(record)],
      );
    }
    for (const record of state.salarySlips || []) {
      await connection.execute(
        'INSERT INTO salary_slips (id, branch_id, book_type, payload) VALUES (?, ?, ?, ?)',
        [String(record.id), branchOf(record), record.bookType || 'accounted', json(record)],
      );
    }
    for (const release of state.appReleases || []) {
      await connection.execute(
        'INSERT INTO app_releases (id, version_name, build_number, status, payload) VALUES (?, ?, ?, ?, ?)',
        [
          String(release.id), release.versionName || null, Number(release.buildNumber) || null,
          release.status || null, json(release),
        ],
      );
    }
    for (const log of state.auditLogs || []) {
      await connection.execute(
        'INSERT INTO audit_logs (id, branch_id, book_type, module_key, action, entity, created_at, payload) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        [
          String(log.id), branchOf(log), log.bookType || 'accounted', log.moduleKey || null, log.action || null, log.entity || null,
          log.timestamp || null, json(log),
        ],
      );
    }
    for (let index = 0; index < (state.syncQueue || []).length; index += 1) {
      const item = state.syncQueue[index];
      await connection.execute(
        'INSERT INTO sync_queue (id, branch_id, book_type, client_uuid, event_type, payload) VALUES (?, ?, ?, ?, ?, ?)',
        [String(item.id || `sync-${index}`), branchOf(item), item.bookType || 'accounted', item.clientUuid || item.client_uuid || null, item.eventType || null, json(item)],
      );
    }

    for (const [collection, recordId, branchId, bookType, payload] of appDataRows(state, branchOf)) {
      await connection.execute(
        'INSERT INTO app_data (collection_name, record_id, branch_id, book_type, payload) VALUES (?, ?, ?, ?, ?)',
        [collection, recordId, branchId, bookType, payload],
      );
    }
    await connection.commit();
  } catch (error) {
    await connection.rollback();
    throw error;
  } finally {
    connection.release();
  }
}

async function readState() {
  const state = {};
  for (const [collection, table] of Object.entries(collectionTables)) {
    const [rows] = await pool.execute(`SELECT payload FROM \`${table}\` ORDER BY id`);
    state[collection] = rows.map((row) => parsePayload(row.payload));
  }

  const [appRows] = await pool.execute(
    'SELECT collection_name, record_id, payload FROM app_data WHERE collection_name <> ? ORDER BY collection_name, record_id',
    ['__meta__'],
  );
  for (const collection of appDataCollections) {
    const rows = appRows.filter((row) => row.collection_name === collection);
    const marker = rows.find((row) => row.record_id === '__collection__');
    if (marker) {
      state[collection] = rows
        .filter((row) => row.record_id !== '__collection__')
        .map((row) => parsePayload(row.payload));
    } else {
      const value = rows.find((row) => row.record_id === '__value__');
      if (value) state[collection] = parsePayload(value.payload);
    }
  }
  const [markerRows] = await pool.execute(
    'SELECT record_id FROM app_data WHERE collection_name = ? AND record_id = ? LIMIT 1',
    ['__meta__', 'initialized'],
  );
  return markerRows.length || (state.branches || []).length ? state : null;
}

export async function initializeMySqlStore() {
  await checkDatabaseHealth();
  await assertDatabaseSchema();
  const storedState = await readState();
  if (storedState) {
    setDbState({ ...getDb(), ...storedState });
    const scopeChanged = normalizeBusinessState(getDb(), { branchId: getDefaultBranchId(getDb()), bookType: 'accounted' });
    const vehicleChanged = normalizeVehicleLoanState(getDb());
    if (scopeChanged || vehicleChanged) {
      await writeState(getDb());
    }
    return;
  }
  const state = getDb();
  if (!state.branches?.length) {
    throw new Error('No branch exists in MySQL. Startup will not create sample branches. Add the Udumalpet branch, then restart.');
  }
  normalizeBusinessState(state, { branchId: getDefaultBranchId(state), bookType: 'accounted' });
  normalizeVehicleLoanState(getDb());
  await writeState(getDb());
}

let pendingSave = Promise.resolve();

export function serializeDatabaseWrite(work) {
  const nextSave = pendingSave.catch(() => undefined).then(work);
  pendingSave = nextSave;
  nextSave.catch(() => {
    if (pendingSave === nextSave) pendingSave = Promise.resolve();
  });
  return nextSave;
}

export function saveDb() {
  const scope = getRequestScope();
  return serializeDatabaseWrite(() => {
    const state = getDb();
    normalizeBusinessState(state, scope || { branchId: getDefaultBranchId(state), bookType: 'accounted' });
    normalizeVehicleLoanState(state);
    if (state.meta) state.meta.lastUpdated = new Date().toISOString();
    return writeState(clone(state));
  });
}

export function waitForPendingSave() {
  return pendingSave;
}

export async function getScopedRecordIds(branchId, bookType) {
  const [rows] = await pool.execute(
    'SELECT collection_name, record_id FROM app_data WHERE branch_id = ? AND book_type = ?',
    [String(branchId), bookType === 'unaccounted' ? 'unaccounted' : 'accounted'],
  );
  const idsByCollection = new Map(BUSINESS_COLLECTIONS.map((collection) => [collection, new Set()]));
  for (const row of rows) {
    if (idsByCollection.has(row.collection_name)) {
      idsByCollection.get(row.collection_name).add(String(row.record_id));
    }
  }
  return idsByCollection;
}

export { getDb } from './store.js';
export { checkDatabaseHealth, closeMySqlPool, withTransaction };
export { generateUniqueLoanNumber };
export {
  generateDocNumber,
  logAudit,
  logLogin,
  nextId,
  nextCustomerId,
  postVoucher,
  reverseVoucher,
} from './store.js';
