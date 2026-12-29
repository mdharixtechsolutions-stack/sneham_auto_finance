import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import '../services/offline_queue_service.dart';
import '../widgets/app_icons.dart';
import 'collection_screen.dart';
import 'create_loan_sheet.dart';

class _ModuleDef {
  final String id;
  final String permission;
  final String title;
  final String dataKey;
  final String subtitle;
  final List<_SubModuleDef> children;

  const _ModuleDef({
    required this.id,
    required this.permission,
    required this.title,
    required this.dataKey,
    required this.subtitle,
    this.children = const [],
  });
}

class _SubModuleDef {
  final String id;
  final String title;
  final String dataKey;
  const _SubModuleDef(this.id, this.title, this.dataKey);
}

const _adminRoles = {'superadmin', 'admin', 'manager'};

const List<_ModuleDef> _modules = [
  _ModuleDef(
    id: 'customers',
    permission: 'customer',
    title: 'Customer',
    dataKey: 'customers',
    subtitle: 'Customer profiles & KYC',
  ),
  _ModuleDef(
    id: 'loans',
    permission: 'loans',
    title: 'Loan Entry',
    dataKey: 'loans',
    subtitle: 'Vehicle, Mortgage, FD & Seizing',
    children: [
      _SubModuleDef('loan-vehicle', 'Vehicle Loan', 'loans'),
      _SubModuleDef('loan-mortgage', 'Mortgage Loan', 'loans'),
      _SubModuleDef('loan-fd', 'FD Entry', 'fixedDeposits'),
      _SubModuleDef('loan-seizing', 'Seizing Entry', 'seizures'),
    ],
  ),
  _ModuleDef(
    id: 'billing',
    permission: 'billing',
    title: 'Billing',
    dataKey: 'receipts',
    subtitle: 'Receipts & UPI QR collections',
  ),
  _ModuleDef(
    id: 'pending',
    permission: 'pending',
    title: 'Pending List',
    dataKey: 'followups',
    subtitle: 'Overdue, Keys, Docs & Bounces',
    children: [
      _SubModuleDef('pending-vehicle', 'Vehicle Loan Pending', 'loans'),
      _SubModuleDef('pending-mortgage', 'Mortgage Loan Pending', 'loans'),
      _SubModuleDef('pending-keys', 'Key Pending', 'loans'),
      _SubModuleDef('pending-docs', 'Doc Pending', 'loans'),
      _SubModuleDef('pending-map', 'Live Route Map', 'routeStops'),
      _SubModuleDef('pending-expiry', 'RC / Ins / FC / Permit', 'loans'),
      _SubModuleDef('pending-blacklist', 'Blacklist & Defaulters', 'blacklist'),
      _SubModuleDef('pending-bounces', 'Cheque / NACH Bounce', 'bounces'),
    ],
  ),
  _ModuleDef(
    id: 'accounts',
    permission: 'accounts',
    title: 'Accounts',
    dataKey: 'vouchers',
    subtitle: 'Vouchers, ledgers and day-end',
    children: [
      _SubModuleDef('accounts-ledger', 'Ledgers', 'ledgers'),
      _SubModuleDef('accounts-voucher', 'Vouchers', 'vouchers'),
      _SubModuleDef('accounts-daybook', 'Day book', 'vouchers'),
      _SubModuleDef('accounts-cashbook', 'Cash book', 'vouchers'),
      _SubModuleDef('accounts-cash-tally', 'Cash handovers', 'cashHandovers'),
      _SubModuleDef('accounts-bankbook', 'Bank book', 'vouchers'),
      _SubModuleDef('accounts-trial-balance', 'Trial balance', 'ledgers'),
      _SubModuleDef('accounts-pnl', 'Profit and loss', 'vouchers'),
      _SubModuleDef('accounts-branch-pnl', 'Branch P&L', 'vouchers'),
      _SubModuleDef('accounts-investors', 'Investors', 'investors'),
      _SubModuleDef('accounts-balance-sheet', 'Balance sheet', 'ledgers'),
    ],
  ),
  _ModuleDef(
    id: 'reports',
    permission: 'reports',
    title: 'Reports',
    dataKey: 'loans',
    subtitle: 'Portfolio and collection summary',
    children: [
      _SubModuleDef('reports-demand-collection', 'Demand collection', 'loans'),
      _SubModuleDef('reports-active', 'Active loans', 'loans'),
      _SubModuleDef('reports-closed', 'Closed loans', 'loans'),
      _SubModuleDef('reports-agent', 'Agent reports', 'agents'),
      _SubModuleDef('reports-dealer', 'Dealer reports', 'dealers'),
      _SubModuleDef('reports-staff-collections', 'Staff collections', 'receipts'),
      _SubModuleDef('reports-login-history', 'Login history', 'loginHistory'),
      _SubModuleDef('reports-total', 'Total loans', 'loans'),
      _SubModuleDef('reports-principal', 'Principal balance', 'loans'),
      _SubModuleDef('reports-interest', 'Interest balance', 'loans'),
      _SubModuleDef('reports-processing-fees', 'Processing fees', 'loans'),
      _SubModuleDef('reports-penalty', 'Penalties', 'loans'),
      _SubModuleDef('reports-insurance-margin', 'Insurance margin', 'loans'),
      _SubModuleDef('reports-seizing', 'Seizing report', 'seizures'),
      _SubModuleDef('reports-seizing-bata', 'Seizing expenses', 'vouchers'),
    ],
  ),
  _ModuleDef(
    id: 'staff',
    permission: 'staff',
    title: 'Staff',
    dataKey: 'users',
    subtitle: 'Staff access and attendance',
    children: [
      _SubModuleDef('staff-details', 'Staff directory', 'users'),
      _SubModuleDef('staff-attendance', 'Attendance', 'attendance'),
      _SubModuleDef('staff-salary', 'Salary slips', 'salarySlips'),
      _SubModuleDef('staff-approvals', 'Approvals', 'backdatedApprovals'),
    ],
  ),
  _ModuleDef(
    id: 'masters',
    permission: 'master',
    title: 'Master data',
    dataKey: 'branches',
    subtitle: 'Branches, locations, agents and dealers',
    children: [
      _SubModuleDef('master-branches', 'Branches', 'branches'),
      _SubModuleDef('master-locations', 'Locations', 'locations'),
      _SubModuleDef('master-vehicles', 'Vehicle catalog', 'vehicleCatalog'),
      _SubModuleDef('master-agents', 'Agents', 'agents'),
      _SubModuleDef('master-dealers', 'Dealers', 'dealers'),
    ],
  ),
  _ModuleDef(
    id: 'settings',
    permission: 'settings',
    title: 'Settings',
    dataKey: 'company',
    subtitle: 'Company and app configuration',
    children: [
      _SubModuleDef('settings-company', 'Company profile', 'company'),
      _SubModuleDef('settings-prefix', 'Document prefixes', 'settings'),
      _SubModuleDef('settings-receipt', 'Receipt design', 'settings'),
      _SubModuleDef('settings-templates', 'Loan templates', 'templates'),
      _SubModuleDef('settings-mobile-apk', 'Mobile app release', 'appReleases'),
      _SubModuleDef('settings-language', 'Languages', 'settings'),
    ],
  ),
];

String _money(dynamic value) {
  final numVal = (value is num)
      ? value.round()
      : (double.tryParse(value?.toString() ?? '0')?.round() ?? 0);
  final formatted = _formatIndian(numVal.abs());
  return '${numVal < 0 ? '-' : ''}₹$formatted';
}

String _formatIndian(int n) {
  final s = n.toString();
  if (s.length <= 3) return s;
  final last3 = s.substring(s.length - 3);
  var rest = s.substring(0, s.length - 3);
  final parts = <String>[];
  while (rest.length > 2) {
    parts.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) parts.insert(0, rest);
  return '${parts.join(',')},$last3';
}

String _shortDate(dynamic value) {
  if (value == null) return '—';
  final s = value.toString();
  return s.length >= 10 ? s.substring(0, 10) : (s.isEmpty ? '—' : s);
}

class CrmShellScreen extends StatefulWidget {
  final Map<String, dynamic> user;
  final VoidCallback onLogout;

  const CrmShellScreen({
    super.key,
    required this.user,
    required this.onLogout,
  });

  @override
  State<CrmShellScreen> createState() => _CrmShellScreenState();
}

class _CrmShellScreenState extends State<CrmShellScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _searchController = TextEditingController();

  String _screen = 'home';
  String? _subScreen;
  Map<String, dynamic>? _state;
  String _loadError = '';
  bool _loading = true;
  int _queueCount = 0;
  Map<String, dynamic>? _selectedLoan;
  String _demandFromDate = DateTime.now().toIso8601String().substring(0, 10);
  String _demandToDate = DateTime.now().toIso8601String().substring(0, 10);
  String _demandFilter = 'all'; // 'all' | 'paid' | 'unpaid'

  bool get _isAdmin => _adminRoles.contains(widget.user['roleSlug']?.toString());

  Map<String, dynamic> get _permissions {
    final fromState = (_state?['user'] as Map<String, dynamic>?)?['permissions'];
    if (fromState is Map<String, dynamic>) return fromState;
    final fromUser = widget.user['permissions'];
    if (fromUser is Map<String, dynamic>) return fromUser;
    return {};
  }

  bool _canAccess(String module, [String action = 'view']) {
    if (_isAdmin) return true;
    final modPerms = _permissions[module];
    if (modPerms is Map) return modPerms[action] == true;
    return false;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final next = await ApiService.request('/api/state');
      final q = await OfflineQueueService.getQueuedEvents();
      if (!mounted) return;
      setState(() {
        _state = next;
        _queueCount = q.length;
        _loadError = '';
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _syncQueue() async {
    try {
      final res = await OfflineQueueService.flushQueue();
      if (!mounted) return;
      _showDialog(
        'Sync Complete',
        'Synced ${res.syncedCount}; conflicts ${res.conflictCount}; failed ${res.failedCount}; remaining ${res.remainingCount}.',
      );
      await _load();
    } catch (e) {
      if (mounted) _showDialog('Sync Failed', e.toString());
    }
  }

  Future<void> _switchBranch(String branchId) async {
    try {
      final res = await ApiService.request(
        '/api/auth/context',
        method: 'POST',
        body: {
          'branchId': branchId,
          'bookType': _state?['bookType'] ?? 'accounted',
        },
      );
      await ApiService.saveSession(
        token: res['token']?.toString(),
        refreshToken: res['refreshToken']?.toString(),
      );
      await _load();
    } catch (e) {
      if (mounted) _showDialog('Branch change failed', e.toString());
    }
  }

  Future<void> _switchBook(String bookType) async {
    try {
      final res = await ApiService.request(
        '/api/auth/context',
        method: 'POST',
        body: {
          'branchId': _state?['activeBranchId'],
          'bookType': bookType,
        },
      );
      await ApiService.saveSession(
        token: res['token']?.toString(),
        refreshToken: res['refreshToken']?.toString(),
      );
      await _load();
    } catch (e) {
      if (mounted) _showDialog('Book change failed', e.toString());
    }
  }

  Future<void> _toggleStaffLock(Map<String, dynamic> staff) async {
    try {
      await ApiService.request(
        '/api/staff/${staff['id']}/lock',
        method: 'PATCH',
        body: {'isLocked': !(staff['isLocked'] == true)},
      );
      await _load();
    } catch (e) {
      if (mounted) _showDialog('Access update failed', e.toString());
    }
  }

  Future<void> _resolvePending(Map<String, dynamic> loan, String pendingType) async {
    try {
      if (pendingType == 'key') {
        await ApiService.request(
          '/api/loans/${loan['id']}/key-status',
          method: 'PATCH',
          body: {'submitted': true},
        );
      } else if (pendingType == 'docs') {
        await ApiService.request(
          '/api/loans/${loan['id']}/doc-status',
          method: 'PATCH',
          body: {'markAllReceived': true},
        );
      }
      await _load();
    } catch (e) {
      if (mounted) _showDialog('Could not update pending item', e.toString());
    }
  }

  List<Map<String, dynamic>> _listOf(String key) {
    final raw = _state?[key];
    if (raw is! List) return [];
    return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Map<String, Map<String, dynamic>> get _customersById {
    final map = <String, Map<String, dynamic>>{};
    for (final c in _listOf('customers')) {
      final id = c['id']?.toString();
      if (id != null) map[id] = c;
    }
    return map;
  }

  List<Map<String, dynamic>> _pendingRecords() {
    final rows = <Map<String, dynamic>>[];
    for (final item in _listOf('followups')) {
      rows.add({...item, 'pendingType': 'followup'});
    }
    for (final loan in _listOf('loans')) {
      final st = loan['status']?.toString().toLowerCase() ?? '';
      if (st == 'overdue' || st == 'due') {
        rows.add({...loan, 'pendingType': 'due'});
      }
      final vehicle = loan['vehicle'];
      if (vehicle is Map && vehicle['duplicateKeySubmitted'] != true) {
        rows.add({...loan, 'pendingType': 'key'});
      }
      final missingDocs = loan['missingDocs'];
      final mortgage = loan['mortgage'];
      if ((missingDocs is List && missingDocs.isNotEmpty) ||
          (vehicle is Map &&
              (vehicle['rcStatus'] == 'pending' ||
                  vehicle['hpStatus'] == 'pending')) ||
          (mortgage is Map && mortgage['docHandoverStatus'] == 'pending')) {
        rows.add({...loan, 'pendingType': 'docs'});
      }
    }
    return rows;
  }

  List<Map<String, dynamic>> _matchingRows(
    _ModuleDef? activeModule,
    _SubModuleDef? activeChild,
  ) {
    final query = _searchController.text.trim().toLowerCase();
    final customersById = _customersById;

    if (_screen == 'loans') {
      List<Map<String, dynamic>> rows;
      if (_subScreen == 'loan-vehicle') {
        rows = _listOf('loans').where((l) => l['loanType'] == 'vehicle').toList();
      } else if (_subScreen == 'loan-mortgage') {
        rows = _listOf('loans').where((l) => l['loanType'] == 'mortgage').toList();
      } else if (_subScreen == 'loan-fd') {
        rows = _listOf('fixedDeposits');
      } else if (_subScreen == 'loan-seizing') {
        rows = _listOf('seizures');
      } else {
        rows = _listOf('loans');
      }
      if (query.isEmpty) return rows;
      return rows.where((loan) {
        final cust = customersById[loan['customerId']?.toString()];
        final hay =
            '${loan['loanNo']} ${loan['status']} ${cust?['fullName']} ${cust?['phone']}'
                .toLowerCase();
        return hay.contains(query);
      }).toList();
    }

    if (_screen == 'pending') {
      var rows = _pendingRecords();
      if (_subScreen == 'pending-keys') {
        rows = rows.where((i) => i['pendingType'] == 'key').toList();
      } else if (_subScreen == 'pending-docs') {
        rows = rows.where((i) => i['pendingType'] == 'docs').toList();
      } else if (_subScreen == 'pending-vehicle') {
        rows = rows
            .where((i) => i['pendingType'] == 'due' && i['loanType'] == 'vehicle')
            .toList();
      } else if (_subScreen == 'pending-mortgage') {
        rows = rows
            .where((i) => i['pendingType'] == 'due' && i['loanType'] == 'mortgage')
            .toList();
      } else if (_subScreen == 'pending-blacklist') {
        rows = _listOf('blacklist');
      } else if (_subScreen == 'pending-bounces') {
        rows = _listOf('bounces');
      }
      if (query.isEmpty) return rows;
      return rows.where((item) {
        final cust = customersById[item['customerId']?.toString()];
        final hay =
            '${item['loanNo'] ?? ''} ${item['customerName'] ?? ''} ${cust?['fullName'] ?? ''} ${item['pendingType'] ?? ''} ${item['status'] ?? ''}'
                .toLowerCase();
        return hay.contains(query);
      }).toList();
    }

    final dataKey = activeChild?.dataKey ?? activeModule?.dataKey ?? '';
    final rows = _listOf(dataKey);
    if (query.isEmpty) return rows;
    return rows.where((item) {
      return item.values.any((v) =>
          (v is String || v is num) && v.toString().toLowerCase().contains(query));
    }).toList();
  }

  void _showDialog(String title, String message) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _openCreateCustomerModal() {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final cityCtrl = TextEditingController();
    final addrCtrl = TextEditingController();
    final occCtrl = TextEditingController();
    final incCtrl = TextEditingController();
    var saving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: const Color(0xFFF4F7FB),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            MediaQuery.of(ctx).viewInsets.bottom + MediaQuery.of(ctx).viewPadding.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('New customer',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w800)),
                        Text('Saved to the active branch',
                            style: TextStyle(
                                fontSize: 11, color: Color(0xFF64748B))),
                      ],
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('Close'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _modalField('Full name *', nameCtrl),
                _modalField('Mobile number *', phoneCtrl,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ]),
                _modalField('City', cityCtrl),
                _modalField('Address', addrCtrl, maxLines: 2),
                _modalField('Occupation', occCtrl),
                _modalField('Monthly income', incCtrl,
                    keyboardType: TextInputType.number),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (nameCtrl.text.trim().isEmpty ||
                              phoneCtrl.text.trim().isEmpty) {
                            _showDialog('Required details missing',
                                'Enter the customer name and mobile number.');
                            return;
                          }
                          setModalState(() => saving = true);
                          try {
                            await ApiService.request(
                              '/api/customers',
                              method: 'POST',
                              body: {
                                'fullName': nameCtrl.text.trim(),
                                'phone': phoneCtrl.text.trim(),
                                'city': cityCtrl.text.trim(),
                                'address': addrCtrl.text.trim(),
                                'occupation': occCtrl.text.trim(),
                                'monthlyIncome':
                                    double.tryParse(incCtrl.text) ?? 0,
                                'branchId': _state?['activeBranchId'],
                              },
                            );
                            if (ctx.mounted) Navigator.of(ctx).pop();
                            await _load();
                            if (mounted) {
                              _showDialog('Customer saved',
                                  'The customer profile was added to the active branch.');
                            }
                          } catch (e) {
                            if (mounted) {
                              _showDialog('Could not save customer', e.toString());
                            }
                          } finally {
                            if (ctx.mounted) setModalState(() => saving = false);
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(saving ? 'Saving…' : 'Save customer'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openCreateVoucherModal() {
    var type = 'expense';
    var ledgerName = '';
    var paymentMode = 'cash';
    final amountCtrl = TextEditingController();
    final narrationCtrl = TextEditingController();
    var saving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: const Color(0xFFF4F7FB),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final ledgers = _listOf('ledgers')
              .where((l) => l['group'] == (type == 'income' ? 'Income' : 'Expense'))
              .toList();
          return Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              MediaQuery.of(ctx).viewInsets.bottom + MediaQuery.of(ctx).viewPadding.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('New voucher',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w800)),
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: const Text('Close'),
                      ),
                    ],
                  ),
                  Row(
                    children: ['expense', 'income'].map((t) {
                      final active = type == t;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: OutlinedButton(
                            onPressed: () => setModalState(() {
                              type = t;
                              ledgerName = '';
                            }),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: active
                                  ? const Color(0xFFEFF6FF)
                                  : Colors.white,
                            ),
                            child: Text(t.toUpperCase()),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: ledgerName.isEmpty ? null : ledgerName,
                    hint: const Text('Select ledger *'),
                    items: ledgers
                        .map((l) => DropdownMenuItem(
                              value: l['name'].toString(),
                              child: Text(l['name'].toString()),
                            ))
                        .toList(),
                    onChanged: (v) =>
                        setModalState(() => ledgerName = v ?? ''),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _modalField('Amount *', amountCtrl,
                      keyboardType: TextInputType.number),
                  Row(
                    children: ['cash', 'bank'].map((m) {
                      final active = paymentMode == m;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: OutlinedButton(
                            onPressed: () =>
                                setModalState(() => paymentMode = m),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: active
                                  ? const Color(0xFFEFF6FF)
                                  : Colors.white,
                            ),
                            child: Text(m.toUpperCase()),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  _modalField('Narration', narrationCtrl, maxLines: 2),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: saving
                        ? null
                        : () async {
                            final amt = double.tryParse(amountCtrl.text) ?? 0;
                            if (ledgerName.isEmpty || amt <= 0) {
                              _showDialog('Required details missing',
                                  'Choose a ledger and enter a positive amount.');
                              return;
                            }
                            setModalState(() => saving = true);
                            try {
                              await ApiService.request(
                                '/api/vouchers',
                                method: 'POST',
                                body: {
                                  'type': type,
                                  'ledgerName': ledgerName,
                                  'paymentMode': paymentMode,
                                  'amount': amt,
                                  'narration': narrationCtrl.text.trim(),
                                  'branchId': _state?['activeBranchId'],
                                },
                              );
                              if (ctx.mounted) Navigator.of(ctx).pop();
                              await _load();
                              if (mounted) {
                                _showDialog('Voucher saved',
                                    'The voucher and its journal entry were posted.');
                              }
                            } catch (e) {
                              if (mounted) {
                                _showDialog('Could not save voucher', e.toString());
                              }
                            } finally {
                              if (ctx.mounted) {
                                setModalState(() => saving = false);
                              }
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(saving ? 'Posting…' : 'Post voucher'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDemandCollectionReport() {
    final todayIso = DateTime.now().toIso8601String().substring(0, 10);
    final customersById = _customersById;
    final allRows = <Map<String, dynamic>>[];

    for (final loan in _listOf('loans')) {
      final st = loan['status']?.toString().toLowerCase() ?? '';
      if (!{'active', 'overdue', 'due', 'closed', 'foreclosed'}.contains(st)) continue;
      final cust = customersById[loan['customerId']?.toString()];
      final schedule = loan['schedule'];
      if (schedule is! List) continue;
      for (final rawInst in schedule) {
        if (rawInst is! Map) continue;
        final dueDate = rawInst['dueDate']?.toString() ?? '';
        if (dueDate.length < 10) continue;
        final dueDay = dueDate.substring(0, 10);
        if (dueDay.compareTo(_demandFromDate) < 0 ||
            dueDay.compareTo(_demandToDate) > 0) continue;
        final demandAmt = (rawInst['emiAmount'] is num)
            ? (rawInst['emiAmount'] as num).toDouble()
            : (double.tryParse(rawInst['emiAmount']?.toString() ?? '0') ?? 0);
        final paidP = (rawInst['paidPrincipal'] is num)
            ? (rawInst['paidPrincipal'] as num).toDouble()
            : (double.tryParse(rawInst['paidPrincipal']?.toString() ?? '0') ?? 0);
        final paidI = (rawInst['paidInterest'] is num)
            ? (rawInst['paidInterest'] as num).toDouble()
            : (double.tryParse(rawInst['paidInterest']?.toString() ?? '0') ?? 0);
        final paidAmt = paidP + paidI;
        final balanceAmt = (demandAmt - paidAmt) < 0 ? 0.0 : (demandAmt - paidAmt);
        final isPaid = rawInst['status']?.toString().toLowerCase() == 'paid' ||
            (demandAmt > 0 && paidAmt >= demandAmt - 0.01);
        allRows.add({
          'dueDate': dueDate.substring(0, 10),
          'loan': loan,
          'loanNo': loan['loanNo'] ?? loan['id'] ?? '',
          'borrower': cust?['fullName'] ?? loan['customerId'] ?? '—',
          'phone': cust?['phone'] ?? '—',
          'installmentNo': rawInst['installmentNo'] ?? 1,
          'demandAmt': demandAmt,
          'paidAmt': paidAmt,
          'balanceAmt': balanceAmt,
          'isPaid': isPaid,
          'statusLabel': isPaid ? 'Paid' : (paidAmt > 0 ? 'Partial' : 'Non-Paid'),
        });
      }
    }

    final paidRows = allRows.where((r) => r['isPaid'] == true).toList();
    final unpaidRows = allRows.where((r) => r['isPaid'] != true).toList();
    final totalDemand = allRows.fold<double>(0, (s, r) => s + (r['demandAmt'] as double));
    final totalPaid = allRows.fold<double>(0, (s, r) => s + (r['paidAmt'] as double));
    final totalUnpaid = allRows.fold<double>(0, (s, r) => s + (r['balanceAmt'] as double));
    final pct = totalDemand > 0 ? (totalPaid / totalDemand * 100).toStringAsFixed(1) : '0.0';

    final visibleRows = _demandFilter == 'paid'
        ? paidRows
        : (_demandFilter == 'unpaid' ? unpaidRows : allRows);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Demand Collection Report',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        const Text(
          'EMI demand between selected dates with Paid and Non-Paid filters',
          style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  final initial = DateTime.tryParse(_demandFromDate) ?? DateTime.now();
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: initial,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2035),
                  );
                  if (picked != null && mounted) {
                    final pickedIso = picked.toIso8601String().substring(0, 10);
                    setState(() {
                      _demandFromDate = pickedIso;
                      if (_demandToDate.compareTo(pickedIso) < 0) {
                        _demandToDate = pickedIso;
                      }
                    });
                  }
                },
                icon: const Icon(Icons.calendar_today_outlined, size: 16),
                label: Text('From $_demandFromDate'),
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  final initial = DateTime.tryParse(_demandToDate) ?? DateTime.now();
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: initial,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2035),
                  );
                  if (picked != null && mounted) {
                    final pickedIso = picked.toIso8601String().substring(0, 10);
                    setState(() {
                      _demandToDate = pickedIso;
                      if (_demandFromDate.compareTo(pickedIso) > 0) {
                        _demandFromDate = pickedIso;
                      }
                    });
                  }
                },
                icon: const Icon(Icons.calendar_today_outlined, size: 16),
                label: Text('To $_demandToDate'),
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: ElevatedButton(
            onPressed: () => setState(() {
              _demandFromDate = todayIso;
              _demandToDate = todayIso;
            }),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            child: const Text('Today'),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (final opt in const [
              ('all', 'All', Color(0xFF2563EB)),
              ('paid', 'Paid', Color(0xFF059669)),
              ('unpaid', 'Non-Paid', Color(0xFFDC2626)),
            ])
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: ChoiceChip(
                    label: Center(
                      child: Text(
                        opt.$2,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          color: _demandFilter == opt.$1 ? Colors.white : const Color(0xFF334155),
                        ),
                      ),
                    ),
                    selected: _demandFilter == opt.$1,
                    selectedColor: opt.$3,
                    backgroundColor: Colors.white,
                    onSelected: (_) => setState(() => _demandFilter = opt.$1),
                    showCheckmark: false,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.75,
          children: [
            _kpiMini('Total Demand (${allRows.length})', _money(totalDemand), const Color(0xFFEFF6FF), const Color(0xFF1D4ED8)),
            _kpiMini('Paid (${paidRows.length})', _money(totalPaid), const Color(0xFFECFDF5), const Color(0xFF047857)),
            _kpiMini('Non-Paid (${unpaidRows.length})', _money(totalUnpaid), const Color(0xFFFEF2F2), const Color(0xFFB91C1C)),
            _kpiMini('Collection %', '$pct%', const Color(0xFFFFFBEB), const Color(0xFFB45309)),
          ],
        ),
        const SizedBox(height: 14),
        if (visibleRows.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Text(
              'No EMI demand records for this date & filter.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF64748B)),
            ),
          )
        else
          for (final r in visibleRows)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${r['borrower']} · #${r['installmentNo']}',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${r['loanNo']} · ${r['phone']}',
                          style: const TextStyle(color: Color(0xFF64748B), fontSize: 11),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'EMI ${_money(r['demandAmt'])} · Paid ${_money(r['paidAmt'])} · Bal ${_money(r['balanceAmt'])}',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF334155)),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: r['isPaid'] == true ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          r['statusLabel'].toString(),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: r['isPaid'] == true ? const Color(0xFF15803D) : const Color(0xFFB91C1C),
                          ),
                        ),
                      ),
                      if (r['isPaid'] != true && _canAccess('billing', 'create')) ...[
                        const SizedBox(height: 6),
                        ElevatedButton(
                          onPressed: () => setState(() => _selectedLoan = r['loan'] as Map<String, dynamic>),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2563EB),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            minimumSize: Size.zero,
                          ),
                          child: const Text('Collect', style: TextStyle(fontSize: 11)),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
      ],
    );
  }

  Future<void> _launchLoanWizard({bool isOldLoan = false, String initialType = 'vehicle'}) async {
    if (_state == null) return;
    final created = await showCreateLoanWizard(
      context,
      state: _state!,
      isOldLoan: isOldLoan,
      initialType: initialType,
    );
    if (created == true) {
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isOldLoan ? 'Old Loan saved successfully.' : 'Loan created & saved.'),
            backgroundColor: const Color(0xFF059669),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _openQuickActionsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          18,
          12,
          18,
          MediaQuery.of(ctx).viewPadding.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const Text(
                'Quick Actions',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
              ),
              const SizedBox(height: 12),
              if (_canAccess('loans', 'create')) ...[
                _actionSheetTile(ctx, Icons.directions_car_outlined, 'New Vehicle Loan', 'Create a fresh 2W/3W/4W loan', const Color(0xFF2563EB), () => _launchLoanWizard(isOldLoan: false, initialType: 'vehicle')),
                _actionSheetTile(ctx, Icons.home_work_outlined, 'New Mortgage Loan', 'Create a property-backed loan', const Color(0xFF7C3AED), () => _launchLoanWizard(isOldLoan: false, initialType: 'mortgage')),
                _actionSheetTile(ctx, Icons.menu_book_outlined, 'Old Loan (Book Note)', 'Enter March / April book loan', const Color(0xFFD97706), () => _launchLoanWizard(isOldLoan: true, initialType: 'vehicle')),
              ],
              if (_canAccess('customer', 'create'))
                _actionSheetTile(ctx, Icons.person_add_alt_1_outlined, 'Add Customer', 'Create borrower KYC profile', const Color(0xFF059669), _openCreateCustomerModal),
              if (_canAccess('accounts', 'create'))
                _actionSheetTile(ctx, Icons.receipt_long_outlined, 'New Voucher', 'Post income or expense entry', const Color(0xFF0284C7), _openCreateVoucherModal),
              if (_canAccess('reports'))
                _actionSheetTile(ctx, Icons.fact_check_outlined, 'Demand Collection Report', 'Check Paid & Non-Paid today', const Color(0xFF0D9488), () {
                  setState(() {
                    _screen = 'reports';
                    _subScreen = 'reports-demand-collection';
                  });
                }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _actionSheetTile(BuildContext ctx, IconData icon, String title, String subtitle, Color color, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          Navigator.of(ctx).pop();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.18)),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
                    Text(subtitle, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: color, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _quickPill(IconData icon, String label, Color color, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: color.withValues(alpha: 0.25)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: color)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kpiMini(String label, String value, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: fg.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: fg)),
          const SizedBox(height: 4),
          FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: fg))),
        ],
      ),
    );
  }

  Widget _modalField(
    String label,
    TextEditingController ctrl, {
    TextInputType? keyboardType,
    int maxLines = 1,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF334155))),
          const SizedBox(height: 5),
          TextField(
            controller: ctrl,
            keyboardType: keyboardType,
            maxLines: maxLines,
            inputFormatters: inputFormatters,
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_selectedLoan != null) {
      final cust = _customersById[_selectedLoan!['customerId']?.toString()];
      return CollectionScreen(
        loan: _selectedLoan!,
        customer: cust,
        onBack: () {
          setState(() => _selectedLoan = null);
          _load();
        },
      );
    }

    final visibleModules =
        _modules.where((m) => _canAccess(m.permission)).toList();
    final activeModule = _modules.where((m) => m.id == _screen).firstOrNull;
    final activeChild =
        activeModule?.children.where((c) => c.id == _subScreen).firstOrNull;
    final title = _screen == 'home'
        ? 'Overview'
        : _screen == 'more'
            ? 'More'
            : (activeChild?.title ?? activeModule?.title ?? 'SNEHAM AUTO FINANCE');

    final tabItems = <(String, String, IconData)>[
      ('home', 'Home', Icons.dashboard_outlined),
      if (_canAccess('customer'))
        ('customers', 'Customers', Icons.people_outline),
      if (_canAccess('loans'))
        ('loans', _isAdmin ? 'Loans' : 'Route', Icons.directions_car_outlined),
      ('more', 'More', Icons.grid_view_outlined),
    ];

    final currentTabIndex =
        tabItems.indexWhere((element) => element.$1 == _screen);

    final allowedBranches = _listOf('allowedBranches');
    final allowedBookTypes = (_state?['allowedBookTypes'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        [];

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        toolbarHeight: 64,
        shape: const Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
        leading: _screen != 'home'
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: Color(0xFF1E293B)),
                onPressed: () {
                  setState(() {
                    if (_subScreen != null) {
                      _subScreen = null;
                    } else {
                      _screen = 'home';
                    }
                  });
                },
              )
            : const Padding(
                padding: EdgeInsets.all(10),
                child: SafLogo(size: 38),
              ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'SNEHAM AUTO FINANCE',
              style: TextStyle(
                color: Color(0xFF0F172A),
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            Text(
              title,
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 11),
            ),
          ],
        ),
        actions: [
          if (allowedBranches.length > 1)
            PopupMenuButton<String>(
              tooltip: 'Switch branch',
              onSelected: _switchBranch,
              icon: const Icon(Icons.store_outlined, color: Color(0xFF1D4ED8)),
              itemBuilder: (_) => allowedBranches
                  .map((b) => PopupMenuItem(
                        value: b['id'].toString(),
                        child: Text(
                          '${b['code']} — ${b['name']}',
                          style: TextStyle(
                            fontWeight: _state?['activeBranchId'] == b['id']
                                ? FontWeight.w800
                                : FontWeight.w500,
                          ),
                        ),
                      ))
                  .toList(),
            ),
          if (allowedBookTypes.length > 1)
            PopupMenuButton<String>(
              tooltip: 'Switch book',
              onSelected: _switchBook,
              icon: const Icon(Icons.book_outlined, color: Color(0xFF1D4ED8)),
              itemBuilder: (_) => allowedBookTypes
                  .map((bt) => PopupMenuItem(
                        value: bt,
                        child: Text(
                          bt == 'accounted' ? 'Accounted (ACC)' : 'Unaccounted (UNACC)',
                          style: TextStyle(
                            fontWeight: _state?['bookType'] == bt
                                ? FontWeight.w800
                                : FontWeight.w500,
                          ),
                        ),
                      ))
                  .toList(),
            ),
          IconButton(
            tooltip: 'Refresh CRM',
            icon: const Icon(Icons.refresh, color: Color(0xFF1E293B)),
            onPressed: _load,
          ),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout, color: Color(0xFFDC2626), size: 21),
            onPressed: widget.onLogout,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _state == null
                ? ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      const SizedBox(height: 80),
                      const Text(
                        'CRM connection failed',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      Text(_loadError,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Color(0xFF64748B))),
                      const SizedBox(height: 16),
                      Center(
                        child: ElevatedButton(
                          onPressed: _load,
                          child: const Text('Try again'),
                        ),
                      ),
                    ],
                  )
                : _buildBody(visibleModules, activeModule, activeChild),
      ),
      floatingActionButton: (_state != null &&
              const {'home', 'customers', 'loans', 'accounts', 'reports'}.contains(_screen))
          ? FloatingActionButton(
              tooltip: 'Quick Action',
              onPressed: _openQuickActionsSheet,
              backgroundColor: const Color(0xFF0878E8),
              foregroundColor: Colors.white,
              elevation: 4,
              child: const Icon(Icons.add, size: 28),
            )
          : null,
      bottomNavigationBar: SafeArea(
        top: false,
        child: NavigationBar(
          backgroundColor: Colors.white,
          selectedIndex: currentTabIndex >= 0 ? currentTabIndex : 0,
          onDestinationSelected: (idx) {
            setState(() {
              _screen = tabItems[idx].$1;
              _subScreen = null;
              _searchController.clear();
            });
          },
          destinations: tabItems
              .map((t) => NavigationDestination(icon: Icon(t.$3), label: t.$2))
              .toList(),
        ),
      ),
    );
  }

  Widget _buildBody(
    List<_ModuleDef> visibleModules,
    _ModuleDef? activeModule,
    _SubModuleDef? activeChild,
  ) {
    if (_screen == 'home') return _buildHome();
    if (_screen == 'more') return _buildMore(visibleModules);
    if (activeModule != null &&
        activeModule.children.isNotEmpty &&
        _subScreen == null) {
      return GridView.count(
        padding: const EdgeInsets.all(16),
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.15,
        children: activeModule.children
            .map((c) => _tileCard(
                  c.title,
                  '${activeModule.title} · CRM records',
                  () => setState(() {
                    _subScreen = c.id;
                    _searchController.clear();
                  }),
                  iconId: c.id,
                ))
            .toList(),
      );
    }

    final dashboard = (_state?['summary'] as Map<String, dynamic>?) ?? {};
    final rows = _matchingRows(activeModule, activeChild);

    if (_screen == 'reports') {
      if (_subScreen == 'reports-demand-collection') {
        return _buildDemandCollectionReport();
      }
      final metrics = [
        ('Total loan amount', _money(dashboard['totalLoanAmount'])),
        ('Principal balance', _money(dashboard['principalBalance'])),
        ('Interest receivable', _money(dashboard['interestReceivable'])),
        ('Today’s collections', _money(dashboard['todayCollectionTotal'])),
        ('Cash in hand', _money(dashboard['cashInHand'])),
        ('Bank balance', _money(dashboard['bankBalance'])),
      ];
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final m in metrics) _recordCard(m.$1, '', m.$2),
          if (activeChild != null)
            for (var i = 0; i < rows.length && i < 30; i++)
              _buildGenericRow(rows[i]),
        ],
      );
    }

    if (_screen == 'settings') {
      final company = (_state?['company'] as Map<String, dynamic>?) ?? {};
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _recordCard(
            company['name']?.toString() ?? 'Company',
            company['phone']?.toString() ?? '',
            company['address']?.toString() ?? '',
          ),
          _recordCard(
            'Active branch',
            _state?['activeBranchName']?.toString() ?? '—',
            _state?['activeBranchId']?.toString() ?? '',
          ),
          _recordCard(
            'Account',
            (widget.user['email'] ?? widget.user['username'] ?? '').toString(),
            widget.user['roleSlug']?.toString() ?? '',
          ),
          _recordCard(
            'API Endpoint',
            ApiService.baseUrl,
            'Offline queue pending: $_queueCount',
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          activeChild?.title ?? activeModule?.title ?? '',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          activeModule?.subtitle ?? '',
          style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Search ${activeModule?.title.toLowerCase() ?? 'records'}',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (_screen == 'customers' && _canAccess('customer', 'create'))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ElevatedButton(
              onPressed: _openCreateCustomerModal,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
              ),
              child: const Text('+ Add customer'),
            ),
          ),
        if (_screen == 'loans' &&
            (_subScreen == 'loan-vehicle' || _subScreen == 'loan-mortgage') &&
            _canAccess('loans', 'create'))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _launchLoanWizard(
                      isOldLoan: true,
                      initialType: _subScreen == 'loan-mortgage' ? 'mortgage' : 'vehicle',
                    ),
                    icon: const Icon(Icons.menu_book_outlined, size: 17),
                    label: const Text('Old Loan Entry', style: TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFB45309),
                      side: const BorderSide(color: Color(0xFFF59E0B)),
                      backgroundColor: const Color(0xFFFFFBEB),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _launchLoanWizard(
                      isOldLoan: false,
                      initialType: _subScreen == 'loan-mortgage' ? 'mortgage' : 'vehicle',
                    ),
                    icon: const Icon(Icons.add, size: 17),
                    label: const Text('New Loan', style: TextStyle(fontSize: 12)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (_screen == 'accounts' && _canAccess('accounts', 'create'))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ElevatedButton(
              onPressed: _openCreateVoucherModal,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
              ),
              child: const Text('+ New voucher'),
            ),
          ),
        if (rows.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Text(
              'No records found in this section.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF64748B)),
            ),
          )
        else
          for (final item in rows)
            (_screen == 'loans' &&
                    (_subScreen == 'loan-vehicle' ||
                        _subScreen == 'loan-mortgage' ||
                        _subScreen == null))
                ? _buildLoanRow(item)
                : _buildGenericRow(item),
      ],
    );
  }

  Widget _buildHome() {
    final dashboard = (_state?['summary'] as Map<String, dynamic>?) ?? {};
    final dueLoans = _listOf('loans').where((l) {
      final st = l['status']?.toString().toLowerCase() ?? '';
      return st == 'active' || st == 'overdue' || st == 'due';
    }).toList();

    final branches = _listOf('branches');
    final activeBranchName = branches
            .where((b) => b['id'] == _state?['activeBranchId'])
            .firstOrNull?['name']
            ?.toString() ??
        widget.user['activeBranchName']?.toString() ??
        'Your CRM overview';

    final cards = [
      ('Active Loans', '${dashboard['activeTotalCount'] ?? 0}', const Color(0xFF2563EB)),
      ('Total Loan Amount', _money(dashboard['totalLoanAmount']), const Color(0xFF4F46E5)),
      ("Today's Collection", _money(dashboard['todayCollectionTotal']), const Color(0xFF059669)),
      ('Pending Dues', _money(dashboard['pendingDuesAmount']), const Color(0xFFD97706)),
      ('Closed Loans', '${dashboard['closedCount'] ?? 0}', const Color(0xFF0D9488)),
      ('Principal / Int. Bal.', _money(dashboard['principalBalance']), const Color(0xFF0284C7)),
      ('Active / Closed FDs', '${dashboard['activeFdCount'] ?? 0} / ${dashboard['closedFdCount'] ?? 0}', const Color(0xFF7C3AED)),
      ('Seized Vehicles', '${dashboard['seizedCount'] ?? 0}', const Color(0xFFDC2626)),
      ('Cash-in-Hand', _money(dashboard['cashInHand']), const Color(0xFF16A34A)),
      ('Bank Balance', _money(dashboard['bankBalance']), const Color(0xFF0369A1)),
    ];

    final quickIds = ['customers', 'loans', 'billing', 'pending', 'reports', 'accounts']
        .where((id) => _canAccess(_modules.firstWhere((m) => m.id == id).permission))
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF0B3B83),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'SNEHAM AUTO FINANCE',
                style: TextStyle(
                  color: Color(0xFFBFDBFE),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Good day, ${(widget.user['fullName']?.toString() ?? 'there').split(' ').first}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                activeBranchName,
                style:
                    const TextStyle(color: Color(0xFFDBEAFE), fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              if (_canAccess('loans', 'create')) ...[
                _quickPill(Icons.add_circle_outline, 'New Loan', const Color(0xFF2563EB), () => _launchLoanWizard()),
                _quickPill(Icons.menu_book_outlined, 'Old Loan', const Color(0xFFD97706), () => _launchLoanWizard(isOldLoan: true)),
              ],
              if (_canAccess('customer', 'create'))
                _quickPill(Icons.person_add_alt_1_outlined, 'Customer', const Color(0xFF059669), _openCreateCustomerModal),
              if (_canAccess('reports'))
                _quickPill(
                  Icons.fact_check_outlined,
                  'Demand Report',
                  const Color(0xFF7C3AED),
                  () => setState(() {
                    _screen = 'reports';
                    _subScreen = 'reports-demand-collection';
                  }),
                ),
              if (_canAccess('accounts', 'create'))
                _quickPill(Icons.receipt_long_outlined, 'Voucher', const Color(0xFF0284C7), _openCreateVoucherModal),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_queueCount > 0 || !_isAdmin)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: OutlinedButton.icon(
              onPressed: _syncQueue,
              icon: const Icon(Icons.sync, size: 18),
              label: Text('Sync Offline Queue ($_queueCount pending)'),
              style: OutlinedButton.styleFrom(
                backgroundColor: const Color(0xFFEFF6FF),
                foregroundColor: const Color(0xFF1D4ED8),
                side: const BorderSide(color: Color(0xFFBFDBFE)),
                padding: const EdgeInsets.symmetric(vertical: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.5,
          children: cards
              .map((c) => Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 24,
                          height: 4,
                          decoration: BoxDecoration(
                            color: c.$3,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(c.$1,
                            style: const TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 11,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(c.$2,
                              style: const TextStyle(
                                  color: Color(0xFF0F172A),
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800)),
                        ),
                      ],
                    ),
                  ))
              .toList(),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _isAdmin ? 'Quick access' : "Today's route",
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            TextButton(onPressed: _load, child: const Text('Refresh')),
          ],
        ),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.28,
          children: quickIds.map((id) {
            final m = _modules.firstWhere((e) => e.id == id);
            return _tileCard(
              m.title,
              m.subtitle,
              () => setState(() {
                _screen = id;
                _subScreen = null;
                _searchController.clear();
              }),
              iconId: m.id,
              borderColor: const Color(0xFFDBEAFE),
              titleColor: const Color(0xFF1D4ED8),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _isAdmin ? 'Recent accounts' : 'Accounts to visit',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            TextButton(
              onPressed: () => setState(() => _screen = 'loans'),
              child: const Text('View all'),
            ),
          ],
        ),
        if (dueLoans.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Text('No due accounts to show.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF64748B))),
          )
        else
          for (final loan in dueLoans.take(6)) _buildLoanRow(loan),
      ],
    );
  }

  Widget _buildMore(List<_ModuleDef> visibleModules) {
    return GridView.count(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.15,
      children: [
        for (final m in visibleModules)
          _tileCard(
            m.title,
            m.subtitle,
            () => setState(() {
              _screen = m.id;
              _subScreen = null;
              _searchController.clear();
            }),
            iconId: m.id,
          ),
        _tileCard(
          'Sign out',
          'End this session securely',
          widget.onLogout,
          iconId: 'logout',
          titleColor: const Color(0xFFB91C1C),
        ),
      ],
    );
  }

  Widget _tileCard(
    String title,
    String subtitle,
    VoidCallback onTap, {
    String? iconId,
    Color borderColor = const Color(0xFFE2E8F0),
    Color titleColor = const Color(0xFF0F172A),
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (iconId != null) ...[
              SvgIconBadge(iconId: iconId, size: 42, iconSize: 22),
              const SizedBox(height: 10),
            ],
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: titleColor,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF64748B),
                fontSize: 10.5,
                height: 1.32,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoanRow(Map<String, dynamic> loan) {
    final customer = _customersById[loan['customerId']?.toString()];
    final bool isMortgage = loan['loanType']?.toString() == 'mortgage';
    final assetMap = isMortgage ? loan['mortgage'] : loan['vehicle'];
    final ref = assetMap is Map
        ? (isMortgage ? assetMap['pattaNo'] : assetMap['regNo'])
        : null;
    final st = loan['status']?.toString().toLowerCase() ?? 'active';
    final collectible =
        _canAccess('billing', 'create') && (st == 'active' || st == 'overdue' || st == 'due');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  customer?['fullName']?.toString() ??
                      loan['customerId']?.toString() ??
                      loan['loanNo']?.toString() ??
                      'Loan',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${loan['loanNo']} · ${ref ?? loan['loanType'] ?? 'Loan'}',
                  style: const TextStyle(color: Color(0xFF64748B), fontSize: 11),
                ),
                Text(
                  'EMI ${_money(loan['emiAmount'])} · $st',
                  style: const TextStyle(color: Color(0xFF64748B), fontSize: 11),
                ),
              ],
            ),
          ),
          if (collectible)
            ElevatedButton(
              onPressed: () => setState(() => _selectedLoan = loan),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                minimumSize: Size.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              child: const Text('Collect', style: TextStyle(fontSize: 11)),
            )
          else
            Text(st,
                style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 10,
                    fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  String _customerDetailLabel(String key) {
    final spaced = key
        .replaceAllMapped(
          RegExp(r'([a-z0-9])([A-Z])'),
          (match) => match[1].toString() + ' ' + match[2].toString(),
        )
        .replaceAll('_', ' ')
        .trim();
    if (spaced.isEmpty) return key;
    return spaced[0].toUpperCase() + spaced.substring(1);
  }

  String _customerDetailValue(dynamic value) {
    if (value == null) return '—';
    if (value is bool) return value ? 'Yes' : 'No';
    if (value is List) {
      return value.isEmpty ? '—' : value.map((item) => item.toString()).join(', ');
    }
    if (value is Map) {
      return value.isEmpty
          ? '—'
          : value.entries
              .map((entry) => entry.key.toString() + ': ' + entry.value.toString())
              .join(' · ');
    }
    final text = value.toString().trim();
    return text.isEmpty ? '—' : text;
  }

  void _showCustomerDetails(Map<String, dynamic> customer) {
    final customerId = customer['id']?.toString() ?? '';
    final linkedLoans = _listOf('loans')
        .where((loan) => loan['customerId']?.toString() == customerId)
        .toList();
    const hiddenFields = {'payload', 'branchId', 'bookType', 'createdAt', 'updatedAt', 'createdBy'};
    final fields = customer.entries
        .where((entry) => !hiddenFields.contains(entry.key) && entry.value != null)
        .toList();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: const Color(0xFFF4F7FB),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => FractionallySizedBox(
        heightFactor: 0.92,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Customer details', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  IconButton(
                    tooltip: 'Close customer details',
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              Text(
                (customer['fullName'] ?? customer['name'] ?? 'Customer').toString(),
                style: const TextStyle(color: Color(0xFF1D4ED8), fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView(
                  children: [
                    for (final field in fields)
                      _recordCard(
                        _customerDetailLabel(field.key),
                        '',
                        _customerDetailValue(field.value),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      'Loans (' + linkedLoans.length.toString() + ')',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    if (linkedLoans.isEmpty)
                      const Text(
                        'No loan records for this customer.',
                        style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
                      )
                    else
                      for (final loan in linkedLoans)
                        _recordCard(
                          (loan['loanNo'] ?? loan['id'] ?? 'Loan').toString(),
                          (loan['loanType'] ?? '').toString(),
                          (loan['status'] ?? '').toString() + ' · ' + _money(loan['emiAmount']),
                        ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGenericRow(Map<String, dynamic> item) {
    final customersById = _customersById;
    if (_screen == 'customers') {
      final location = (item['city'] ?? item['area'] ?? '').toString();
      final status = item['status']?.toString();
      return InkWell(
        onTap: () => _showCustomerDetails(item),
        borderRadius: BorderRadius.circular(14),
        child: _recordCard(
          (item['fullName'] ?? item['name'] ?? 'Customer').toString(),
          (item['phone'] ?? 'No phone').toString() + ' · ' + (item['id'] ?? '').toString(),
          location + (status == null ? '' : ' · ' + status),
        ),
      );
    }
    if (_screen == 'billing') {
      final custName = item['customerName'] ??
          customersById[item['customerId']?.toString()]?['fullName'] ??
          item['loanId'] ??
          '';
      return _recordCard(
        (item['receiptNo'] ?? item['id'] ?? 'Receipt').toString(),
        '$custName · ${_shortDate(item['date'] ?? item['createdAt'])}',
        '${_money(item['amountReceived'] ?? item['amount'])} · ${item['paymentMode'] ?? ''}',
      );
    }
    if (_screen == 'pending') {
      final pType = item['pendingType']?.toString();
      if (pType == 'due') {
        final cust = customersById[item['customerId']?.toString()];
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (cust?['fullName'] ?? item['loanNo'] ?? '').toString(),
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                    Text(
                      '${item['loanNo']} · ${item['dpdDays'] ?? 0} days overdue',
                      style: const TextStyle(
                          color: Color(0xFF64748B), fontSize: 11),
                    ),
                    Text(_money(item['emiAmount']),
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 12)),
                  ],
                ),
              ),
              if (_canAccess('billing', 'create'))
                ElevatedButton(
                  onPressed: () => setState(() => _selectedLoan = item),
                  child: const Text('Collect', style: TextStyle(fontSize: 11)),
                ),
            ],
          ),
        );
      }
      if (pType == 'key' || pType == 'docs') {
        final cust = customersById[item['customerId']?.toString()];
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pType == 'key'
                          ? 'Duplicate key pending'
                          : 'Documents pending',
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                    Text(
                      '${cust?['fullName'] ?? item['customerId']} · ${item['loanNo']}',
                      style: const TextStyle(
                          color: Color(0xFF64748B), fontSize: 11),
                    ),
                  ],
                ),
              ),
              if (_canAccess('pending', 'edit'))
                ElevatedButton(
                  onPressed: () => _resolvePending(item, pType!),
                  child: const Text('Received', style: TextStyle(fontSize: 11)),
                ),
            ],
          ),
        );
      }
    }
    if (_screen == 'staff') {
      final isLocked = item['isLocked'] == true;
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (item['fullName'] ?? item['username'] ?? 'Staff member')
                        .toString(),
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                  Text(
                    '${item['roleSlug'] ?? ''} · ${item['employeeCode'] ?? item['id'] ?? ''}',
                    style: const TextStyle(
                        color: Color(0xFF64748B), fontSize: 11),
                  ),
                ],
              ),
            ),
            if (_canAccess('staff', 'edit'))
              OutlinedButton(
                onPressed: () => _toggleStaffLock(item),
                style: OutlinedButton.styleFrom(
                  foregroundColor: isLocked
                      ? const Color(0xFF2563EB)
                      : const Color(0xFFB91C1C),
                ),
                child: Text(isLocked ? 'Unlock' : 'Lock',
                    style: const TextStyle(fontSize: 11)),
              ),
          ],
        ),
      );
    }
    return _recordCard(
      (item['voucherNo'] ?? item['loanNo'] ?? item['name'] ?? item['id'] ?? 'Record')
          .toString(),
      '${item['type'] ?? item['group'] ?? item['status'] ?? ''} · ${_shortDate(item['date'] ?? item['createdAt'])}',
      '${item['narration'] ?? item['ledgerName'] ?? item['city'] ?? ''}${item['amount'] != null ? ' · ${_money(item['amount'])}' : ''}',
    );
  }

  Widget _recordCard(String title, String subtitle, String detail) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: Color(0xFF0F172A))),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(subtitle,
                style:
                    const TextStyle(color: Color(0xFF64748B), fontSize: 11)),
          ],
          if (detail.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(detail,
                style: const TextStyle(
                    color: Color(0xFF334155),
                    fontSize: 12,
                    fontWeight: FontWeight.w600)),
          ],
        ],
      ),
    );
  }
}
