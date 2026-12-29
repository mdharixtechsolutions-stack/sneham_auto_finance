import React, { useEffect, useMemo, useState } from 'react';
import { Download, Eye, Pencil, Printer, Search, X } from 'lucide-react';
import { api } from '../services/api.js';
import { formatINR } from '../utils/financeEngine.js';
import { Field, PageHeader, SectionCard, inputCls, primaryBtnCls, secondaryBtnCls } from '../components/ui/Primitives.jsx';

const STATUSES = ['promised', 'contacted', 'no_answer', 'escalated', 'followup', 'paid', 'broken_promise', 'rescheduled'];
function todayLocal() {
  const date = new Date();
  return [date.getFullYear(), String(date.getMonth() + 1).padStart(2, '0'), String(date.getDate()).padStart(2, '0')].join('-');
}
function downloadCsv(rows, date) {
  const cell = (value) => '"' + String(value ?? '').replace(/"/g, '""') + '"';
  const header = ['Customer', 'Phone', 'Loan No', 'PTP Date', 'Follow-Up Date', 'PTP Amount', 'Status', 'Remarks', 'Assigned Staff'];
  const content = '\uFEFF' + [header, ...rows.map((row) => [row.customer_name, row.phone, row.loan_no, row.ptp_date, row.follow_up_date, row.ptp_amount, row.status, row.remarks, row.assigned_staff])].map((line) => line.map(cell).join(',')).join('\n');
  const url = URL.createObjectURL(new Blob([content], { type: 'text/csv;charset=utf-8' }));
  const link = document.createElement('a');
  link.href = url;
  link.download = 'ptp-followup-' + date + '.csv';
  link.click();
  URL.revokeObjectURL(url);
}

export default function PtpFollowupReport({ data, onToast, onOpenFullView }) {
  const params = new URLSearchParams(window.location.search);
  const [date, setDate] = useState(() => /^\d{4}-\d{2}-\d{2}$/.test(params.get('date') || '') ? params.get('date') : todayLocal());
  const isAdmin = ['admin', 'superadmin'].includes(data?.user?.roleSlug);
  const [branchId, setBranchId] = useState(() => params.get('branch_id') || data?.activeBranchId || '');
  const [status, setStatus] = useState('');
  const [search, setSearch] = useState('');
  const [rows, setRows] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [editing, setEditing] = useState(null);
  const [details, setDetails] = useState(null);
  const [editStatus, setEditStatus] = useState('promised');
  const [remarks, setRemarks] = useState('');
  const [saving, setSaving] = useState(false);
  const scopedBranch = isAdmin ? (branchId || data?.activeBranchId || '') : (data?.activeBranchId || '');

  useEffect(() => {
    const next = new URL(window.location.href);
    next.searchParams.set('date', date);
    if (scopedBranch) next.searchParams.set('branch_id', scopedBranch);
    else next.searchParams.delete('branch_id');
    window.history.replaceState(window.history.state, '', next.pathname + next.search + next.hash);
  }, [date, scopedBranch]);

  useEffect(() => {
    let active = true;
    const timer = window.setTimeout(async () => {
      setLoading(true);
      setError('');
      try {
        const result = await api.get('/reports/ptp-followup', { date, ...(status ? { status } : {}), ...(search.trim() ? { search: search.trim() } : {}), ...(scopedBranch ? { branch_id: scopedBranch } : {}) });
        if (active) setRows(result.rows || []);
      } catch (err) {
        if (active) { setRows([]); setError(err.message || 'Unable to load the PTP Follow-Up Report.'); }
      } finally { if (active) setLoading(false); }
    }, search ? 250 : 0);
    return () => { active = false; window.clearTimeout(timer); };
  }, [date, status, search, scopedBranch]);

  const amount = useMemo(() => rows.reduce((total, row) => total + (Number(row.ptp_amount) || 0), 0), [rows]);
  const editRow = (row) => { setEditing(row); setEditStatus(row.status || 'promised'); setRemarks(row.remarks || ''); };
  const saveUpdate = async (event) => {
    event.preventDefault();
    setSaving(true);
    try {
      await api.patch('/reports/ptp-followup/' + encodeURIComponent(editing.id), { status: editStatus, remarks, branch_id: scopedBranch });
      setEditing(null);
      onToast?.('PTP follow-up updated.');
      const result = await api.get('/reports/ptp-followup', { date, ...(status ? { status } : {}), ...(search.trim() ? { search: search.trim() } : {}), ...(scopedBranch ? { branch_id: scopedBranch } : {}) });
      setRows(result.rows || []);
    } catch (err) { onToast?.(err.message || 'Unable to update PTP follow-up.', 'error'); }
    finally { setSaving(false); }
  };

  return <div className="w-full min-w-0 space-y-5">
    <PageHeader title="PTP Follow-Up Report" subtitle="Promise-to-pay follow-ups for the selected date and branch" actions={<><button type="button" className={secondaryBtnCls} onClick={() => downloadCsv(rows, date)}><Download className="h-4 w-4" /> Export CSV</button><button type="button" className={secondaryBtnCls} onClick={() => window.print()}><Printer className="h-4 w-4" /> Print</button></>} />
    <SectionCard className="p-4 sm:p-5"><div className="grid grid-cols-1 gap-3 sm:grid-cols-2 xl:grid-cols-4">
      <Field label="On Date"><input type="date" className={inputCls} value={date} onChange={(event) => setDate(event.target.value)} /></Field>
      {isAdmin && <Field label="Branch"><select className={inputCls} value={scopedBranch} onChange={(event) => setBranchId(event.target.value)}>{(data?.allowedBranches || []).map((branch) => <option key={branch.id} value={branch.id}>{branch.name} ({branch.code})</option>)}</select></Field>}
      <Field label="Status"><select className={inputCls} value={status} onChange={(event) => setStatus(event.target.value)}><option value="">All statuses</option>{STATUSES.map((item) => <option key={item} value={item}>{item.replaceAll('_', ' ')}</option>)}</select></Field>
      <Field label="Search customer, phone, loan or remarks"><div className="relative"><Search className="absolute left-3 top-2.5 h-4 w-4 text-slate-400" /><input className={inputCls + ' pl-9'} value={search} onChange={(event) => setSearch(event.target.value)} placeholder="Search report" /></div></Field>
    </div></SectionCard>
    <div className="grid grid-cols-1 gap-4 sm:grid-cols-2"><div className="rounded-2xl border border-blue-100 bg-gradient-to-br from-white to-blue-50 p-5 shadow-sm"><div className="text-sm font-semibold text-slate-500">PTP Follow-Ups</div><div className="mt-1 text-3xl font-bold">{rows.length}</div><div className="mt-1 text-xs text-slate-500">Records on {date}</div></div><div className="rounded-2xl border border-emerald-100 bg-gradient-to-br from-white to-emerald-50 p-5 shadow-sm"><div className="text-sm font-semibold text-slate-500">Total PTP Amount</div><div className="mt-1 text-3xl font-bold">{formatINR(amount)}</div><div className="mt-1 text-xs text-slate-500">Filtered promises for this date</div></div></div>
    <SectionCard title="Follow-Up List" subtitle={loading ? 'Loading report…' : rows.length + ' record(s)'}>
      {error && <p role="alert" className="mx-5 mt-4 rounded-xl border border-rose-200 bg-rose-50 p-3 text-sm text-rose-700">{error}</p>}
      <div className="overflow-x-auto"><table className="w-full min-w-[1050px] text-left text-sm"><thead className="bg-slate-50 text-xs uppercase text-slate-500"><tr>{['Customer', 'Phone', 'Loan No', 'PTP Date', 'Follow-Up Date', 'PTP Amount', 'Status', 'Remarks', 'Assigned Staff', 'Actions'].map((label) => <th key={label} className="px-4 py-3">{label}</th>)}</tr></thead><tbody className="divide-y divide-slate-100">
        {!loading && rows.map((row) => <tr key={row.id} className="align-top hover:bg-slate-50"><td className="px-4 py-3 font-semibold">{row.customer_name || '—'}</td><td className="px-4 py-3">{row.phone || '—'}</td><td className="px-4 py-3 font-mono text-xs">{row.loan_no || '—'}</td><td className="px-4 py-3">{row.ptp_date || '—'}</td><td className="px-4 py-3">{row.follow_up_date || '—'}</td><td className="px-4 py-3 font-semibold">{formatINR(Number(row.ptp_amount) || 0)}</td><td className="px-4 py-3 capitalize">{String(row.status || 'promised').replaceAll('_', ' ')}</td><td className="max-w-56 whitespace-normal px-4 py-3">{row.remarks || '—'}</td><td className="px-4 py-3">{row.assigned_staff || '—'}</td><td className="px-4 py-3"><div className="flex gap-1"><button type="button" className="rounded-lg p-2 hover:bg-slate-100" title="View customer and loan" onClick={() => setDetails(row)}><Eye className="h-4 w-4" /></button><button type="button" className="rounded-lg p-2 text-blue-700 hover:bg-blue-50" title="Update PTP status/remarks" onClick={() => editRow(row)}><Pencil className="h-4 w-4" /></button></div></td></tr>)}
        {!loading && !error && rows.length === 0 && <tr><td colSpan="10" className="px-4 py-14 text-center text-slate-500">No PTP follow-ups found for this date and filter.</td></tr>}{loading && <tr><td colSpan="10" className="px-4 py-14 text-center text-slate-500">Loading PTP follow-ups…</td></tr>}
      </tbody></table></div>
    </SectionCard>
    {(editing || details) && <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/40 p-4" onMouseDown={(event) => { if (event.target === event.currentTarget) { setEditing(null); setDetails(null); } }}><div className="max-h-[90vh] w-full max-w-2xl overflow-y-auto rounded-2xl bg-white shadow-2xl"><div className="flex items-center justify-between border-b px-5 py-4"><h2 className="font-bold">{editing ? 'Update PTP Follow-Up' : 'Customer and Loan Details'}</h2><button type="button" onClick={() => { setEditing(null); setDetails(null); }}><X className="h-4 w-4" /></button></div>
      {editing && <form className="space-y-4 p-5" onSubmit={saveUpdate}><p className="rounded-xl bg-slate-50 p-3 text-sm"><b>{editing.customer_name}</b> · {editing.loan_no}</p><Field label="PTP status"><select className={inputCls} value={editStatus} onChange={(event) => setEditStatus(event.target.value)}>{STATUSES.map((item) => <option key={item} value={item}>{item.replaceAll('_', ' ')}</option>)}</select></Field><Field label="Remarks"><textarea className={inputCls + ' min-h-28'} maxLength={1000} value={remarks} onChange={(event) => setRemarks(event.target.value)} /></Field><div className="flex justify-end gap-2"><button type="button" className={secondaryBtnCls} onClick={() => setEditing(null)}>Cancel</button><button className={primaryBtnCls} disabled={saving}>{saving ? 'Saving…' : 'Save update'}</button></div></form>}
      {details && <div className="space-y-3 p-5"><div className="grid gap-3 sm:grid-cols-2"><div className="rounded-xl bg-slate-50 p-3"><small>Customer</small><div className="font-semibold">{details.customer_name}</div><div>{details.phone}</div></div><div className="rounded-xl bg-slate-50 p-3"><small>Loan</small><div className="font-semibold">{details.loan_no}</div><div>PTP {details.ptp_date} · {formatINR(Number(details.ptp_amount) || 0)}</div></div></div><pre className="max-h-72 overflow-auto rounded-xl bg-slate-50 p-4 text-xs">{JSON.stringify({ customer: details.customer_details, loan: details.loan_details }, null, 2)}</pre>{onOpenFullView && details.loan_details && <button type="button" className={primaryBtnCls} onClick={() => { onOpenFullView(details.loan_details); setDetails(null); }}>Open full loan</button>}</div>}
    </div></div>}
  </div>;
}
