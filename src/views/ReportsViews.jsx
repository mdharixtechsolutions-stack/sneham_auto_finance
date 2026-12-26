import React, { useEffect, useMemo, useState } from 'react';
import { Download, Printer } from 'lucide-react';
import { PageHeader, SectionCard, Field, inputCls, secondaryBtnCls, primaryBtnCls, statusTextClass, formatLabel } from '../components/ui/Primitives.jsx';
import CompanyPrintBranding from '../components/CompanyPrintBranding.jsx';
import { formatINR, formatINRExact, roundMoney } from '../utils/financeEngine.js';
import { getVehicleCondition } from '../utils/vehicleCondition.js';

function downloadCsv(filename, headers, rows) {
  const esc = (v) => `"${String(v ?? '').replace(/"/g, '""')}"`;
  const csv = `\uFEFF${[headers.map(esc).join(','), ...rows.map((r) => r.map(esc).join(','))].join('\n')}`;
  const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = filename;
  a.click();
  URL.revokeObjectURL(url);
}

const REPORT_META = {
  'reports-demand-collection': { title: 'Demand Collection Report', subtitle: 'Day-wise EMI demand list with Paid and Non-Paid filter options' },
  'reports-today-collections': { title: 'Today Collections Report', subtitle: 'Loan count, receipt count, and Cash vs UPI/Bank collection amount summary' },
  'reports-active': { title: 'Active Loan Report', subtitle: 'All active & overdue Vehicle and Mortgage loan accounts' },
  'reports-closed': { title: 'Closed Loan Report (NOC Status)', subtitle: 'Closed & foreclosed loans with issued Form 35 / NOC numbers' },
  'reports-agent': { title: 'Agent Reports', subtitle: 'Field collection performance and commission summary' },
  'reports-dealer': { title: 'Dealer Reports', subtitle: 'Showroom-wise loan volume, paid commission, and pending payout ledger' },
  'reports-staff-collections': { title: 'Staff-Wise Collections', subtitle: 'Breakdown of receipts collected per staff member (Cash vs UPI/Bank)' },
  'reports-login-history': { title: 'Login History', subtitle: 'Complete audit log of web and mobile sign-in sessions by user and role' },
  'reports-total': { title: 'Total Loan Amount Report', subtitle: 'Complete sanctioned disbursement register across Vehicle & Mortgage' },
  'reports-principal': { title: 'Print Amount (Principal) Report', subtitle: 'Strictly Total Disbursed (Given) vs Total Receivable / Balance Pending' },
  'reports-interest': { title: 'Interest Amount Report', subtitle: 'Strictly Total Expected/Given Interest vs Total Receivable / Pending Interest' },
  'reports-processing-fees': { title: 'Processing Fees Report', subtitle: 'Loan-wise processing fee %, fee amount collected, date, and payment mode' },
  'reports-penalty': { title: 'Penalty & Bounce Reports', subtitle: 'Overdue penalty, bounce charges collected, and outstanding OD dues' },
  'reports-insurance-margin': { title: 'Insurance Margin Report', subtitle: 'Insurance collected from customers vs actual vendor spend and net profit margin per vehicle loan' },
  'reports-seizing': { title: 'Seizing Reports', subtitle: 'Seized vehicles, yard rent, towing/legal charges, release & auction settlement' },
  'reports-seizing-bata': { title: 'Seizing Bata / Recovery Report', subtitle: 'Assigned recovery staff, customer recovery charges billed, staff bata paid, and net recovery margin' },
};

const VEHICLE_CONDITION_REPORTS = new Set([
  'reports-demand-collection', 'reports-today-collections', 'reports-active', 'reports-closed', 'reports-agent', 'reports-dealer',
  'reports-staff-collections', 'reports-total', 'reports-principal',
  'reports-interest', 'reports-processing-fees', 'reports-penalty',
  'reports-insurance-margin', 'reports-seizing', 'reports-seizing-bata',
]);

export default function ReportsViews({ activeView, data, onRefresh }) {
  const [reportLoading, setReportLoading] = useState(Boolean(onRefresh));
  const [reportError, setReportError] = useState('');
  const todayIso = new Date().toISOString().slice(0, 10);
  const [dateFrom, setDateFrom] = useState(
    activeView === 'reports-demand-collection' || activeView === 'reports-today-collections' ? todayIso : '2025-01-01',
  );
  const [dateTo, setDateTo] = useState(
    activeView === 'reports-demand-collection' || activeView === 'reports-today-collections' ? todayIso : new Date(Date.now() + 86400000).toISOString().slice(0, 10),
  );
  const [conditionFilter, setConditionFilter] = useState('all');
  const [paymentStatusFilter, setPaymentStatusFilter] = useState('all');
  const [modeFilter, setModeFilter] = useState('all');

  useEffect(() => {
    if (!onRefresh) return undefined;
    let mounted = true;
    let running = false;
    const refreshReport = async () => {
      if (running) return;
      running = true;
      if (mounted) setReportLoading(true);
      try {
        const latest = await onRefresh({ allowCache: false });
        if (!latest) throw new Error('The report data request was cancelled. Try refreshing again.');
        if (mounted) setReportError('');
      } catch (error) {
        if (mounted) setReportError(error?.message || 'Unable to load report data from the server.');
      } finally {
        running = false;
        if (mounted) setReportLoading(false);
      }
    };
    refreshReport();
    const timer = window.setInterval(refreshReport, 30000);
    return () => {
      mounted = false;
      window.clearInterval(timer);
    };
  }, [activeView, onRefresh]);

  useEffect(() => {
    if (activeView === 'reports-demand-collection' || activeView === 'reports-today-collections') {
      setDateFrom(todayIso);
      setDateTo(todayIso);
      setPaymentStatusFilter('all');
      setModeFilter('all');
    }
  }, [activeView, todayIso]);

  const meta = REPORT_META[activeView] || REPORT_META['reports-active'];

  if (reportLoading && !data) {
    return <SectionCard><div className="py-12 text-center text-sm font-semibold text-slate-600">Loading report data from MySQL…</div></SectionCard>;
  }
  if (reportError) {
    return (
      <SectionCard>
        <div className="py-8 text-center">
          <div className="font-bold text-rose-700">Could not load {meta.title}</div>
          <div className="mt-2 text-sm text-slate-600">{reportError}</div>
          <button
            type="button"
            onClick={async () => {
              setReportLoading(true);
              setReportError('');
              try {
                const latest = await onRefresh?.({ allowCache: false });
                if (!latest) throw new Error('The report data request was cancelled. Try again.');
              } catch (error) {
                setReportError(error?.message || 'Unable to load report data from the server.');
              } finally {
                setReportLoading(false);
              }
            }}
            className={`${primaryBtnCls} mt-4`}
          >Retry</button>
        </div>
      </SectionCard>
    );
  }

  const inRange = (d) => {
    if (!d) return true;
    const ds = String(d).slice(0, 10);
    return (!dateFrom || ds >= dateFrom) && (!dateTo || ds <= dateTo);
  };

  const tableData = useMemo(() => {
    const custName = (id) => (data.customers || []).find((c) => c.id === id)?.fullName || '—';
    const matchesCondition = (loan) => conditionFilter === 'all'
      || (loan.loanType === 'vehicle' && getVehicleCondition(loan) === conditionFilter);
    const loansMatchingCondition = (data.loans || []).filter(matchesCondition);
    const receiptsMatchingCondition = (data.receipts || []).filter((receipt) => {
      if (conditionFilter === 'all') return true;
      const loan = (data.loans || []).find((item) => item.id === receipt.loanId);
      return loan ? matchesCondition(loan) : false;
    });
    const vehicleConditionBreakdown = ['NEW', 'USED'].map((condition) => {
      const loans = (data.loans || []).filter((loan) => loan.loanType === 'vehicle'
        && getVehicleCondition(loan) === condition && inRange(loan.disbursementDate));
      return {
        condition,
        count: loans.length,
        principal: roundMoney(loans.reduce((sum, loan) => sum + (Number(loan.principalAmount) || 0), 0)),
      };
    });

    if (activeView === 'reports-demand-collection') {
      const custById = new Map((data.customers || []).map((c) => [c.id, c]));
      const allDemand = [];
      for (const loan of loansMatchingCondition) {
        if (!['active', 'overdue', 'due', 'closed', 'foreclosed'].includes(String(loan.status || '').toLowerCase())) continue;
        const cust = custById.get(loan.customerId);
        for (const inst of loan.schedule || []) {
          if (!inRange(inst.dueDate)) continue;
          const demandAmt = roundMoney(Number(inst.emiAmount) || 0);
          const paidAmt = roundMoney((Number(inst.paidPrincipal) || 0) + (Number(inst.paidInterest) || 0));
          const balanceAmt = roundMoney(Math.max(0, demandAmt - paidAmt));
          const isPaid = String(inst.status || '').toLowerCase() === 'paid' || (demandAmt > 0 && paidAmt >= demandAmt - 0.01);
          allDemand.push({
            dueDate: inst.dueDate || '—',
            loanNo: loan.loanNo || loan.id,
            borrower: cust?.fullName || loan.customerId || '—',
            phone: cust?.phone || '—',
            installmentNo: inst.installmentNo,
            demandAmt,
            paidAmt,
            balanceAmt,
            isPaid,
            statusLabel: isPaid ? 'Paid' : (paidAmt > 0 ? 'Partial' : 'Non-Paid'),
          });
        }
      }
      allDemand.sort((a, b) => String(a.dueDate).localeCompare(String(b.dueDate)) || String(a.loanNo).localeCompare(String(b.loanNo)));

      const paidItems = allDemand.filter((r) => r.isPaid);
      const unpaidItems = allDemand.filter((r) => !r.isPaid);
      const totalDemandAmt = roundMoney(allDemand.reduce((s, r) => s + r.demandAmt, 0));
      const totalPaidAmt = roundMoney(allDemand.reduce((s, r) => s + r.paidAmt, 0));
      const totalUnpaidAmt = roundMoney(allDemand.reduce((s, r) => s + r.balanceAmt, 0));
      const collectionPct = totalDemandAmt > 0 ? ((totalPaidAmt / totalDemandAmt) * 100).toFixed(1) : '0.0';

      const filtered = paymentStatusFilter === 'paid'
        ? paidItems
        : paymentStatusFilter === 'unpaid'
          ? unpaidItems
          : allDemand;

      return {
        summaryLabel: paymentStatusFilter === 'paid'
          ? `Paid (${paidItems.length} installments)`
          : paymentStatusFilter === 'unpaid'
            ? `Non-Paid (${unpaidItems.length} installments)`
            : `Total Demand (${allDemand.length} installments)`,
        summaryValue: formatINRExact(
          paymentStatusFilter === 'paid'
            ? filtered.reduce((s, r) => s + r.paidAmt, 0)
            : paymentStatusFilter === 'unpaid'
              ? filtered.reduce((s, r) => s + r.balanceAmt, 0)
              : totalDemandAmt
        ),
        headers: ['Due Date', 'Loan No', 'Borrower', 'Phone', 'Inst #', 'Demand (EMI)', 'Paid', 'Balance', 'Status'],
        rows: filtered.map((r) => [r.dueDate, r.loanNo, r.borrower, r.phone, r.installmentNo, r.demandAmt, r.paidAmt, r.balanceAmt, r.statusLabel]),
        numericCols: [4, 5, 6, 7],
        cards: [
          { label: `Total Demand (${allDemand.length})`, value: formatINRExact(totalDemandAmt), theme: 'bg-blue-50 border-blue-200 text-blue-900' },
          { label: `Paid (${paidItems.length})`, value: formatINRExact(totalPaidAmt), theme: 'bg-emerald-50 border-emerald-200 text-emerald-900' },
          { label: `Non-Paid Balance (${unpaidItems.length})`, value: formatINRExact(totalUnpaidAmt), theme: 'bg-rose-50 border-rose-200 text-rose-900' },
          { label: 'Collection %', value: `${collectionPct}%`, theme: 'bg-amber-50 border-amber-200 text-amber-900' },
        ],
        vehicleConditionBreakdown,
      };
    }

    if (activeView === 'reports-today-collections') {
      const custById = new Map((data.customers || []).map((c) => [c.id, c]));
      const loanById = new Map((data.loans || []).map((l) => [l.id, l]));
      const inDateReceipts = receiptsMatchingCondition.filter((r) => inRange(r.receiptDate || r.date || r.createdAt));
      const cashTotal = roundMoney(inDateReceipts.filter((r) => String(r.paymentMode || '').toLowerCase() === 'cash').reduce((s, r) => s + (Number(r.amountReceived) || 0), 0));
      const upiBankTotal = roundMoney(inDateReceipts.filter((r) => String(r.paymentMode || '').toLowerCase() !== 'cash').reduce((s, r) => s + (Number(r.amountReceived) || 0), 0));
      const filtered = inDateReceipts.filter((r) => {
        if (modeFilter === 'cash') return String(r.paymentMode || '').toLowerCase() === 'cash';
        if (modeFilter === 'online') return String(r.paymentMode || '').toLowerCase() !== 'cash';
        return true;
      });
      const uniqueLoans = new Set(filtered.map((r) => r.loanId).filter(Boolean)).size;
      const totalAmt = roundMoney(filtered.reduce((s, r) => s + (Number(r.amountReceived) || 0), 0));

      return {
        summaryLabel: `Collected (${uniqueLoans} loan(s) · ${filtered.length} receipt(s))`,
        summaryValue: formatINRExact(totalAmt),
        headers: ['Receipt No', 'Date', 'Loan No', 'Borrower', 'Phone', 'Type', 'Mode', 'Principal', 'Interest', 'Penalty/OD', 'Total', 'Collected By'],
        rows: filtered.map((r) => {
          const loan = loanById.get(r.loanId);
          const cust = custById.get(r.customerId || loan?.customerId);
          return [
            r.receiptNo || r.id,
            String(r.receiptDate || r.date || r.createdAt || '').slice(0, 10),
            loan?.loanNo || r.loanId || '—',
            cust?.fullName || '—',
            cust?.phone || '—',
            formatLabel(r.receiptType || 'emi'),
            String(r.paymentMode || 'cash').toUpperCase(),
            roundMoney(Number(r.principalSplit ?? r.principalPaid) || 0),
            roundMoney(Number(r.interestSplit ?? r.interestPaid) || 0),
            roundMoney((Number(r.penaltySplit ?? r.penaltyPaid) || 0) + (Number(r.bounceSplit ?? r.bouncePaid) || 0)),
            roundMoney(Number(r.amountReceived) || 0),
            r.collectedByName || r.collectedBy || '—',
          ];
        }),
        numericCols: [7, 8, 9, 10],
        cards: [
          { label: 'Loans Collected', value: `${uniqueLoans} loan(s)`, theme: 'bg-blue-50 border-blue-200 text-blue-900' },
          { label: `Total Collected (${filtered.length} receipts)`, value: formatINRExact(totalAmt), theme: 'bg-emerald-50 border-emerald-200 text-emerald-900' },
          { label: 'Cash Collected', value: formatINRExact(cashTotal), theme: 'bg-teal-50 border-teal-200 text-teal-900' },
          { label: 'UPI / Bank Collected', value: formatINRExact(upiBankTotal), theme: 'bg-indigo-50 border-indigo-200 text-indigo-900' },
        ],
        vehicleConditionBreakdown,
      };
    }

    if (activeView === 'reports-active') {
      const list = loansMatchingCondition.filter((l) => ['active', 'overdue'].includes(l.status) && inRange(l.disbursementDate));
      const total = list.reduce((s, l) => s + l.outstandingPrincipal, 0);
      return {
        summaryLabel: 'Total Active Outstanding Principal',
        summaryValue: formatINRExact(total),
        headers: ['Loan No', 'Type', 'Vehicle Condition', 'Borrower', 'Disbursed', 'Principal', 'Outstanding', 'DPD', 'Status'],
        rows: list.map((l) => [l.loanNo, formatLabel(l.loanType), getVehicleCondition(l) || '—', custName(l.customerId), l.disbursementDate, l.principalAmount, l.outstandingPrincipal, l.dpdDays, formatLabel(l.status)]),
        numericCols: [5, 6, 7],
        vehicleConditionBreakdown,
      };
    }

    if (activeView === 'reports-closed') {
      const list = loansMatchingCondition.filter((l) => ['closed', 'foreclosed'].includes(l.status));
      return {
        summaryLabel: 'Closed / Foreclosed Accounts',
        summaryValue: `${list.length} loan(s)`,
        headers: ['Loan No', 'Type', 'Vehicle Condition', 'Borrower', 'Disbursed', 'Sanctioned', 'NOC Number', 'Status'],
        rows: list.map((l) => [l.loanNo, formatLabel(l.loanType), getVehicleCondition(l) || '—', custName(l.customerId), l.disbursementDate, l.principalAmount, l.nocNo || 'Pending', formatLabel(l.status)]),
        numericCols: [5],
        vehicleConditionBreakdown,
      };
    }

    if (activeView === 'reports-agent') {
      const rows = (data.agents || []).map((a) => {
        const assignedLoans = loansMatchingCondition.filter((l) => l.agentId === a.id && inRange(l.disbursementDate));
        const disbursed = assignedLoans.reduce((s, l) => s + l.principalAmount, 0);
        const estComm = Math.round((disbursed * a.commissionPct) / 100);
        return [a.code, a.fullName, a.phone, assignedLoans.length, disbursed, `${a.commissionPct}%`, estComm, formatLabel(a.status || 'active')];
      });
      const totalDisb = rows.reduce((s, r) => s + r[4], 0);
      return {
        summaryLabel: 'Total Portfolio Managed by Agents',
        summaryValue: formatINR(totalDisb),
        headers: ['Code', 'Agent', 'Mobile', 'Loans', 'Portfolio', 'Comm %', 'Est. Comm', 'Status'],
        rows,
        numericCols: [3, 4, 6],
        vehicleConditionBreakdown,
      };
    }

    if (activeView === 'reports-dealer') {
      const rows = (data.dealers || []).map((d) => {
        const cases = loansMatchingCondition.filter((l) => l.dealerId === d.id && inRange(l.disbursementDate));
        const volume = cases.reduce((s, l) => s + l.principalAmount, 0);
        const pending = conditionFilter === 'all'
          ? d.payoutPending
          : cases.reduce((sum, loan) => sum + Math.max(0, (Number(loan.commissionAmount) || 0) - (Number(loan.commissionPaid) || 0)), 0);
        const paid = conditionFilter === 'all'
          ? d.payoutPaid
          : cases.reduce((sum, loan) => sum + (Number(loan.commissionPaid) || 0), 0);
        return [d.code, d.showroomName, d.city, cases.length, volume, paid, pending];
      });
      const selectedPending = rows.reduce((sum, row) => sum + (Number(row[6]) || 0), 0);
      return {
        summaryLabel: 'Total Dealer Pending Payouts',
        summaryValue: formatINR(selectedPending),
        headers: ['Code', 'Showroom', 'City', 'Cases', 'Loan Volume', 'Paid', 'Pending'],
        rows,
        numericCols: [3, 4, 5, 6],
        vehicleConditionBreakdown,
      };
    }

    if (activeView === 'reports-staff-collections') {
      const inRangeReceipts = receiptsMatchingCondition.filter((r) => inRange(r.receiptDate));
      const rows = (data.users || []).map((u) => {
        const staffRcpts = inRangeReceipts.filter((r) => r.collectedBy === u.id || r.collectedBy === u.fullName);
        const cashSum = staffRcpts.filter((r) => r.paymentMode === 'cash').reduce((s, r) => s + (r.amountReceived || 0), 0);
        const digitalSum = staffRcpts.filter((r) => r.paymentMode !== 'cash').reduce((s, r) => s + (r.amountReceived || 0), 0);
        return [u.employeeCode || u.id, u.fullName, formatLabel(u.roleSlug), staffRcpts.length, cashSum, digitalSum, cashSum + digitalSum];
      });
      const grandTotal = rows.reduce((s, r) => s + r[6], 0);
      return {
        summaryLabel: 'Total Staff Collections (Range)',
        summaryValue: formatINRExact(grandTotal),
        headers: ['Code', 'Staff Name', 'Role', 'Receipts', 'Cash', 'UPI / Bank', 'Total Collected'],
        rows,
        numericCols: [3, 4, 5, 6],
        vehicleConditionBreakdown,
      };
    }

    if (activeView === 'reports-login-history') {
      const list = (data.loginHistory || []).filter((lg) => inRange(lg.loggedInAt));
      return {
        summaryLabel: 'Total Login Events',
        summaryValue: `${list.length} session(s)`,
        headers: ['Timestamp', 'User ID', 'User Name', 'Role', 'Method', 'Source', 'Status'],
        rows: list.map((lg) => [lg.loggedInAt, lg.userId, lg.userName, formatLabel(lg.roleSlug), formatLabel(lg.method), lg.source, formatLabel(lg.status)]),
        numericCols: [],
      };
    }

    // STRICTLY: Total Disbursed (Given) vs Total Receivable / Balance Pending
    if (activeView === 'reports-principal') {
      const list = loansMatchingCondition.filter((l) => inRange(l.disbursementDate));
      const totalGiven = roundMoney(list.reduce((s, l) => s + (Number(l.principalAmount) || 0), 0));
      const totalReceivable = roundMoney(list.reduce((s, l) => s + (Number(l.outstandingPrincipal) || 0), 0));
      return {
        cards: [
          { label: 'Total Disbursed (Given)', value: formatINRExact(totalGiven), theme: 'bg-blue-50 border-blue-200 text-blue-950' },
          { label: 'Total Receivable / Balance Pending', value: formatINRExact(totalReceivable), theme: 'bg-amber-50 border-amber-200 text-amber-950' },
        ],
        summaryLabel: 'Balance Pending (Receivable)',
        summaryValue: formatINRExact(totalReceivable),
        headers: ['Loan ID', 'Loan No', 'Vehicle Condition', 'Borrower', 'Disbursed Date', 'Disbursed (Given)', 'Receivable / Balance Pending', 'Status'],
        rows: list.map((l) => [l.id, l.loanNo, getVehicleCondition(l) || '—', custName(l.customerId), l.disbursementDate, Number(l.principalAmount) || 0, Number(l.outstandingPrincipal) || 0, formatLabel(l.status)]),
        numericCols: [5, 6],
        vehicleConditionBreakdown,
      };
    }

    // STRICTLY: Total Expected/Given Interest vs Total Receivable / Pending Interest
    if (activeView === 'reports-interest') {
      const list = loansMatchingCondition.filter((l) => inRange(l.disbursementDate));
      const totalExpected = roundMoney(list.reduce((s, l) => s + (Number(l.totalInterest) || 0), 0));
      const totalPending = roundMoney(list.reduce((s, l) => s + (Number(l.outstandingInterest) || 0), 0));
      return {
        cards: [
          { label: 'Total Expected / Given Interest', value: formatINRExact(totalExpected), theme: 'bg-emerald-50 border-emerald-200 text-emerald-950' },
          { label: 'Total Receivable / Pending Interest', value: formatINRExact(totalPending), theme: 'bg-rose-50 border-rose-200 text-rose-950' },
        ],
        summaryLabel: 'Pending Interest (Receivable)',
        summaryValue: formatINRExact(totalPending),
        headers: ['Loan ID', 'Loan No', 'Vehicle Condition', 'Borrower', 'Interest Method', 'Expected / Given Interest', 'Receivable / Pending Interest', 'Status'],
        rows: list.map((l) => [
          l.id,
          l.loanNo,
          getVehicleCondition(l) || '—',
          custName(l.customerId),
          `${formatLabel(l.interestType || 'flat')} (${l.interestTiming === 'pre' ? 'Pre' : 'Post'})`,
          Number(l.totalInterest) || 0,
          Number(l.outstandingInterest) || 0,
          formatLabel(l.status),
        ]),
        numericCols: [5, 6],
        vehicleConditionBreakdown,
      };
    }

    // NEW: Processing Fees Report
    if (activeView === 'reports-processing-fees') {
      const list = loansMatchingCondition.filter((l) => inRange(l.disbursementDate));
      const totalFees = roundMoney(list.reduce((s, l) => s + (Number(l.processingFee) || 0), 0));
      return {
        summaryLabel: 'Total Processing Fees',
        summaryValue: formatINRExact(totalFees),
        headers: ['Loan ID', 'Loan No', 'Vehicle Condition', 'Customer', 'Loan Amount', 'Fee %', 'Fee Amount', 'Date', 'Payment Mode'],
        rows: list.map((l) => {
          const principal = Number(l.principalAmount) || 0;
          const fee = Number(l.processingFee) || 0;
          const pct = principal > 0 ? `${((fee / principal) * 100).toFixed(2)}%` : '0.00%';
          return [l.id, l.loanNo, getVehicleCondition(l) || '—', custName(l.customerId), principal, l.processingFeePct ? `${l.processingFeePct}%` : pct, fee, l.disbursementDate, formatLabel(l.disbursementMode || 'bank')];
        }),
        numericCols: [4, 6],
        vehicleConditionBreakdown,
      };
    }

    if (activeView === 'reports-penalty') {
      const list = receiptsMatchingCondition.filter((r) => inRange(r.receiptDate));
      const total = list.reduce((s, r) => s + (r.penaltySplit || 0) + (r.bounceSplit || 0), 0);
      return {
        summaryLabel: 'Total Penalty & Bounce Collected',
        summaryValue: formatINRExact(total),
        headers: ['Receipt No', 'Date', 'Borrower', 'Penalty / OD', 'Bounce Charge', 'Waiver'],
        rows: list.map((r) => [r.receiptNo, r.receiptDate, custName(r.customerId), r.penaltySplit || 0, r.bounceSplit || 0, r.waiverAmount || 0]),
        numericCols: [3, 4, 5],
        vehicleConditionBreakdown,
      };
    }

    if (activeView === 'reports-insurance-margin') {
      const list = loansMatchingCondition.filter((l) => l.loanType === 'vehicle' && l.vehicle && inRange(l.vehicle.insuranceStartDate || l.disbursementDate));
      const totalMargin = list.reduce((s, l) => s + ((Number(l.vehicle.insuranceCollected) || 0) - (Number(l.vehicle.insurancePaid) || 0)), 0);
      return {
        summaryLabel: 'Total Insurance Margin / Profit',
        summaryValue: formatINRExact(totalMargin),
        headers: ['Loan No', 'Vehicle Condition', 'Reg No', 'Borrower', 'Insurer', 'Policy No', 'Expiry', 'Collected', 'Actual Paid', 'Margin'],
        rows: list.map((l) => {
          const col = Number(l.vehicle.insuranceCollected) || 0;
          const paid = Number(l.vehicle.insurancePaid) || 0;
          return [
            l.loanNo,
            getVehicleCondition(l),
            l.vehicle.regNo,
            custName(l.customerId),
            l.vehicle.insuranceCompany || '—',
            l.vehicle.insurancePolicyNo || 'Pending',
            l.vehicle.insuranceExpiry || '—',
            col,
            paid,
            col - paid,
          ];
        }),
        numericCols: [7, 8, 9],
        vehicleConditionBreakdown,
      };
    }

    if (activeView === 'reports-seizing-bata') {
      const list = data.seizures.filter((sz) => {
        const loan = data.loans.find((item) => item.id === sz.loanId);
        return inRange(sz.seizedAt) && (conditionFilter === 'all' || (loan && matchesCondition(loan)));
      });
      const totalNet = list.reduce((s, sz) => s + ((Number(sz.customerRecoveryCharge) || 0) - (Number(sz.staffBata) || 0)), 0);
      return {
        summaryLabel: 'Total Net Recovery Margin (Charge - Bata)',
        summaryValue: formatINRExact(totalNet),
        headers: ['Memo No', 'Seized Date', 'Loan', 'Assigned Staff', 'Recovery Charge', 'Staff Bata', 'Net Margin', 'Towing & Legal', 'Status'],
        rows: list.map((sz) => {
          const l = data.loans.find((x) => x.id === sz.loanId);
          const chg = Number(sz.customerRecoveryCharge) || 0;
          const bata = Number(sz.staffBata) || 0;
          return [
            sz.memoNo,
            String(sz.seizedAt || '').slice(0, 10),
            l?.loanNo || sz.loanId,
            sz.seizingAgent,
            chg,
            bata,
            chg - bata,
            (Number(sz.towingCharges) || 0) + (Number(sz.legalCharges) || 0),
            formatLabel(sz.status),
          ];
        }),
        numericCols: [4, 5, 6, 7],
        vehicleConditionBreakdown,
      };
    }

    if (activeView === 'reports-seizing') {
      const list = data.seizures.filter((sz) => {
        const loan = data.loans.find((item) => item.id === sz.loanId);
        return inRange(sz.seizedAt) && (conditionFilter === 'all' || (loan && matchesCondition(loan)));
      });
      return {
        summaryLabel: 'Total Seized Cases in Range',
        summaryValue: `${list.length} vehicle(s)`,
        headers: ['Memo No', 'Seized At', 'Loan', 'Yard', 'Cust Charge', 'Staff Bata', 'Towing', 'Legal', 'Status', 'Settlement'],
        rows: list.map((sz) => {
          const l = data.loans.find((x) => x.id === sz.loanId);
          return [
            sz.memoNo, sz.seizedAt, l?.loanNo || sz.loanId, sz.yardLocation,
            sz.customerRecoveryCharge || 0, sz.staffBata || 0,
            sz.towingCharges, sz.legalCharges, formatLabel(sz.status), sz.settlementAmount || 0,
          ];
        }),
        numericCols: [4, 5, 6, 7, 9],
        vehicleConditionBreakdown,
      };
    }

    // reports-total
    const list = loansMatchingCondition.filter((l) => inRange(l.disbursementDate));
    const total = list.reduce((s, l) => s + l.principalAmount, 0);
    return {
      summaryLabel: 'Total Sanctioned Loan Amount',
      summaryValue: formatINRExact(total),
      headers: ['Loan No', 'Type', 'Vehicle Condition', 'Borrower', 'Disbursed', 'Principal', 'Total Interest', 'Total Payable', 'Status'],
      rows: list.map((l) => [l.loanNo, formatLabel(l.loanType), getVehicleCondition(l) || '—', custName(l.customerId), l.disbursementDate, l.principalAmount, l.totalInterest, l.totalPayable, formatLabel(l.status)]),
      numericCols: [5, 6, 7],
      vehicleConditionBreakdown,
    };
  }, [activeView, data, dateFrom, dateTo, conditionFilter, paymentStatusFilter, modeFilter]);

  return (
    <div className="space-y-5">
      <CompanyPrintBranding company={data.company} />
      <PageHeader
        title={meta.title}
        subtitle={meta.subtitle}
        actions={
          <>
            <button
              type="button"
              onClick={() => downloadCsv(`${activeView}.csv`, tableData.headers, tableData.rows)}
              className={secondaryBtnCls}
            >
              <Download className="w-4 h-4" />
              Export CSV
            </button>
            <button type="button" onClick={() => window.print()} className={primaryBtnCls}>
              <Printer className="w-4 h-4" />
              Print / PDF
            </button>
          </>
        }
      />
      {reportLoading && <div className="text-xs font-medium text-blue-700" role="status">Refreshing live report data…</div>}

      {tableData.cards && (
        <div className={`grid grid-cols-1 sm:grid-cols-2 ${tableData.cards.length === 4 ? 'lg:grid-cols-4' : ''} gap-4`}>
          {tableData.cards.map((card) => (
            <div key={card.label} className={`p-5 rounded-2xl border ${card.theme}`}>
              <div className="text-xs font-semibold opacity-80">{card.label}</div>
              <div className="text-2xl font-extrabold font-mono tabular-nums mt-1">{card.value}</div>
            </div>
          ))}
        </div>
      )}
      {tableData.vehicleConditionBreakdown && (
        <div className="grid grid-cols-2 gap-3 no-print">
          {tableData.vehicleConditionBreakdown.map(({ condition, count, principal }) => (
            <div key={condition} className={`rounded-xl border px-3 py-2 ${condition === 'NEW' ? 'bg-blue-50 border-blue-200' : 'bg-amber-50 border-amber-200'}`}>
              <div className="text-xs font-semibold text-slate-600">{condition === 'NEW' ? 'New Vehicle Portfolio' : 'Used Vehicle Portfolio'}</div>
              <div className="text-lg font-extrabold font-mono tabular-nums text-slate-900">{count} <span className="text-xs font-semibold">loans</span></div>
              <div className="text-xs font-mono tabular-nums text-slate-700">{formatINR(principal)}</div>
            </div>
          ))}
        </div>
      )}

      <SectionCard>
        <div className="flex flex-wrap items-end justify-between gap-4 mb-4 pb-4 border-b border-slate-100 no-print">
          <div className="flex flex-wrap items-end gap-3">
            <Field label="From Date">
              <input type="date" className={inputCls} value={dateFrom} onChange={(e) => setDateFrom(e.target.value)} />
            </Field>
            <Field label="To Date">
              <input type="date" className={inputCls} value={dateTo} onChange={(e) => setDateTo(e.target.value)} />
            </Field>
            {VEHICLE_CONDITION_REPORTS.has(activeView) && (
              <Field label="Vehicle Condition">
                <select className={inputCls} value={conditionFilter} onChange={(e) => setConditionFilter(e.target.value)}>
                  <option value="all">New / Used / All</option>
                  <option value="NEW">New Vehicle</option>
                  <option value="USED">Used Vehicle</option>
                </select>
              </Field>
            )}
            {activeView === 'reports-today-collections' && (
              <>
                <Field label="Payment Mode">
                  <div className="inline-flex rounded-xl border border-slate-200 bg-slate-50 p-1">
                    {[
                      { id: 'all', label: 'All' },
                      { id: 'cash', label: 'Cash' },
                      { id: 'online', label: 'UPI / Bank' },
                    ].map((opt) => (
                      <button
                        key={opt.id}
                        type="button"
                        onClick={() => setModeFilter(opt.id)}
                        className={`px-3 py-1.5 rounded-lg text-xs font-bold transition ${
                          modeFilter === opt.id
                            ? 'bg-emerald-600 text-white shadow-sm'
                            : 'text-slate-600 hover:bg-white'
                        }`}
                      >
                        {opt.label}
                      </button>
                    ))}
                  </div>
                </Field>
                <button
                  type="button"
                  onClick={() => { setDateFrom(todayIso); setDateTo(todayIso); }}
                  className={secondaryBtnCls}
                >
                  Today
                </button>
              </>
            )}
            {activeView === 'reports-demand-collection' && (
              <>
                <Field label="Payment Status">
                  <div className="inline-flex rounded-xl border border-slate-200 bg-slate-50 p-1">
                    {[
                      { id: 'all', label: 'All' },
                      { id: 'paid', label: 'Paid' },
                      { id: 'unpaid', label: 'Non-Paid' },
                    ].map((opt) => (
                      <button
                        key={opt.id}
                        type="button"
                        onClick={() => setPaymentStatusFilter(opt.id)}
                        className={`px-3 py-1.5 rounded-lg text-xs font-bold transition ${
                          paymentStatusFilter === opt.id
                            ? opt.id === 'paid'
                              ? 'bg-emerald-600 text-white shadow-sm'
                              : opt.id === 'unpaid'
                                ? 'bg-rose-600 text-white shadow-sm'
                                : 'bg-blue-600 text-white shadow-sm'
                            : 'text-slate-600 hover:bg-white'
                        }`}
                      >
                        {opt.label}
                      </button>
                    ))}
                  </div>
                </Field>
                <button
                  type="button"
                  onClick={() => { setDateFrom(todayIso); setDateTo(todayIso); }}
                  className={secondaryBtnCls}
                >
                  Today
                </button>
              </>
            )}
          </div>
          <div className="px-4 py-2.5 rounded-xl bg-blue-50 border border-blue-200 text-right">
            <div className="text-[11px] font-semibold text-blue-700">{tableData.summaryLabel}</div>
            <div className="text-lg font-extrabold font-mono tabular-nums text-blue-950">{tableData.summaryValue}</div>
          </div>
        </div>

        <div className="overflow-x-auto">
          <table className="w-full text-xs">
            <thead>
              <tr className="border-b border-slate-200 text-slate-500 text-left">
                {tableData.headers.map((h, idx) => (
                  <th
                    key={h}
                    className={`py-2 pr-3 font-semibold whitespace-nowrap ${
                      tableData.numericCols.includes(idx) ? 'text-right' : ''
                    }`}
                  >
                    {h}
                  </th>
                ))}
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-100">
              {tableData.rows.length === 0 ? (
                <tr>
                  <td colSpan={tableData.headers.length} className="py-8 text-center text-slate-500">
                    No records found for selected date range.
                  </td>
                </tr>
              ) : (
                tableData.rows.map((r, rIdx) => (
                  <tr key={rIdx} className="hover:bg-slate-50/70">
                    {r.map((cell, cIdx) => {
                      const isNum = tableData.numericCols.includes(cIdx);
                      const isStatus = tableData.headers[cIdx]?.toLowerCase().includes('status');
                      const display =
                        isNum && typeof cell === 'number' && !['Loans', 'Cases', 'DPD', 'Receipts'].includes(tableData.headers[cIdx])
                          ? formatINR(cell)
                          : cell;
                      return (
                        <td
                          key={cIdx}
                          className={`py-2.5 pr-3 whitespace-nowrap ${
                            isNum ? 'text-right font-mono tabular-nums font-semibold text-slate-900' : 'text-slate-700'
                          } ${isStatus ? statusTextClass(cell) : ''}`}
                        >
                          {display}
                        </td>
                      );
                    })}
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </div>
      </SectionCard>
    </div>
  );
}
