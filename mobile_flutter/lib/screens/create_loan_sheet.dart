import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';

String _fmtInr(num value) {
  final n = value.round();
  final s = n.abs().toString();
  String formatted;
  if (s.length <= 3) {
    formatted = s;
  } else {
    final last3 = s.substring(s.length - 3);
    var rest = s.substring(0, s.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    formatted = '${parts.join(',')},$last3';
  }
  return '${n < 0 ? '-' : ''}₹$formatted';
}

Future<bool?> showCreateLoanWizard(
  BuildContext context, {
  required Map<String, dynamic> state,
  bool isOldLoan = false,
  String initialType = 'vehicle',
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _CreateLoanWizardSheet(
      state: state,
      initialOldLoan: isOldLoan,
      initialType: initialType,
    ),
  );
}

class _CreateLoanWizardSheet extends StatefulWidget {
  final Map<String, dynamic> state;
  final bool initialOldLoan;
  final String initialType;

  const _CreateLoanWizardSheet({
    required this.state,
    required this.initialOldLoan,
    required this.initialType,
  });

  @override
  State<_CreateLoanWizardSheet> createState() => _CreateLoanWizardSheetState();
}

class _CreateLoanWizardSheetState extends State<_CreateLoanWizardSheet> {
  int _step = 0; // 0: Type & Customer, 1: Asset & Linkage, 2: Terms & Review
  bool _saving = false;

  late bool _isOldLoan;
  late String _loanType;
  String _customerMode = 'existing'; // 'existing' | 'new'
  String _customerId = '';
  String _customerSearch = '';

  String _locationId = '';
  String _agentId = '';
  String _dealerId = '';
  String _vehicleCondition = 'NEW';
  String _vehicleType = '2W';
  String _interestType = 'flat';
  String _interestTiming = 'post';
  String _repaymentType = 'emi';
  final String _penaltyType = 'percentage';
  String _disbursementMode = 'bank';

  String _disbursementDate = DateTime.now().toIso8601String().substring(0, 10);
  String _firstEmiDate = '';

  // Old loan fields
  final _paidEmisCtrl = TextEditingController(text: '0');
  final _bookRefCtrl = TextEditingController();

  // Inline new customer fields (matches Web CRM exactly)
  final _ncNameCtrl = TextEditingController();
  final _ncPhoneCtrl = TextEditingController();
  final _ncAadhaarCtrl = TextEditingController();
  final _ncPanCtrl = TextEditingController();
  final _ncCityCtrl = TextEditingController(text: 'Udumalpet');
  final _ncAreaCtrl = TextEditingController();
  final _ncAddressCtrl = TextEditingController();
  final _ncOccupationCtrl = TextEditingController();

  // Asset fields
  final _brandCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  final _regNoCtrl = TextEditingController();
  final _chassisCtrl = TextEditingController();
  final _engineCtrl = TextEditingController();
  final _pattaCtrl = TextEditingController();
  final _marketValCtrl = TextEditingController();

  // Financial terms
  final _principalCtrl = TextEditingController();
  final _rateCtrl = TextEditingController(text: '14');
  late final TextEditingController _tenureCtrl;
  late final TextEditingController _docFeeCtrl;
  final _penaltyRateCtrl = TextEditingController(text: '2');

  @override
  void initState() {
    super.initState();
    _isOldLoan = widget.initialOldLoan;
    _loanType = widget.initialType;
    _tenureCtrl = TextEditingController(text: _loanType == 'mortgage' ? '48' : '24');
    _docFeeCtrl = TextEditingController(text: _loanType == 'mortgage' ? '5000' : '1200');
    final locs = _listOf('locations');
    if (locs.isNotEmpty) _locationId = locs.first['id'].toString();
    if (_listOf('customers').isEmpty) _customerMode = 'new';
  }

  @override
  void dispose() {
    for (final c in [
      _paidEmisCtrl, _bookRefCtrl,
      _ncNameCtrl, _ncPhoneCtrl, _ncAadhaarCtrl, _ncPanCtrl, _ncCityCtrl, _ncAreaCtrl, _ncAddressCtrl, _ncOccupationCtrl,
      _brandCtrl, _modelCtrl, _regNoCtrl, _chassisCtrl, _engineCtrl, _pattaCtrl, _marketValCtrl,
      _principalCtrl, _rateCtrl, _tenureCtrl, _docFeeCtrl, _penaltyRateCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  List<Map<String, dynamic>> _listOf(String key) {
    final raw = widget.state[key];
    if (raw is! List) return [];
    return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  double get _principal => double.tryParse(_principalCtrl.text) ?? 0;
  double get _rate => double.tryParse(_rateCtrl.text) ?? 14;
  int get _tenure => (int.tryParse(_tenureCtrl.text) ?? 24).clamp(1, 240);
  double get _docFee => double.tryParse(_docFeeCtrl.text) ?? 0;
  int get _paidEmis => (int.tryParse(_paidEmisCtrl.text) ?? 0).clamp(0, _tenure);

  double get _preInterestDeducted =>
      _interestTiming == 'pre' ? (_principal * (_rate / 100) / 12) : 0;
  double get _totalInterest => _principal * (_rate / 100) * (_tenure / 12);
  double get _totalPayable => _principal + _totalInterest;
  double get _monthlyEmi => _tenure > 0 ? (_totalPayable / _tenure) : 0;
  double get _netDisbursed => (_principal - _docFee - _preInterestDeducted).clamp(0, double.infinity);

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? const Color(0xFFDC2626) : const Color(0xFF0F172A),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _nextStep() {
    if (_step == 0) {
      if (_customerMode == 'existing') {
        if (_customerId.isEmpty) {
          _showSnack('Select a customer or switch to New Customer.', isError: true);
          return;
        }
      } else {
        if (_ncNameCtrl.text.trim().isEmpty) {
          _showSnack('Enter Customer Full Name.', isError: true);
          return;
        }
        final phone = _ncPhoneCtrl.text.trim();
        if (!RegExp(r'^[6-9]\d{9}$').hasMatch(phone)) {
          _showSnack('Enter a valid 10-digit Indian mobile number.', isError: true);
          return;
        }
      }
      setState(() => _step = 1);
    } else if (_step == 1) {
      setState(() => _step = 2);
    }
  }

  Future<void> _submit() async {
    if (_principal <= 0) {
      _showSnack('Enter a valid loan principal amount.', isError: true);
      return;
    }
    setState(() => _saving = true);
    try {
      final body = <String, dynamic>{
        'customerMode': _customerMode,
        if (_customerMode == 'existing') 'customerId': _customerId,
        if (_customerMode == 'new')
          'newCustomer': {
            'fullName': _ncNameCtrl.text.trim(),
            'phone': _ncPhoneCtrl.text.trim(),
            'aadhaar': _ncAadhaarCtrl.text.trim(),
            'pan': _ncPanCtrl.text.trim().toUpperCase(),
            'state': 'Tamil Nadu',
            'district': 'Tiruppur',
            'city': _ncCityCtrl.text.trim(),
            'area': _ncAreaCtrl.text.trim(),
            'address': _ncAddressCtrl.text.trim(),
            'occupation': _ncOccupationCtrl.text.trim(),
          },
        'branchId': widget.state['activeBranchId'] ?? 'BR-1',
        'locationId': _locationId,
        'agentId': _agentId,
        'dealerId': _dealerId,
        'loanType': _loanType,
        'principalAmount': _principal,
        'annualInterestRate': _rate,
        'tenure': _tenure,
        'frequency': 'monthly',
        'interestType': _interestType,
        'interestTiming': _interestTiming,
        'repaymentType': _loanType == 'mortgage' ? _repaymentType : 'emi',
        'processingFee': 0,
        'docFee': _docFee,
        'penaltyType': _penaltyType,
        'penaltyRate': double.tryParse(_penaltyRateCtrl.text) ?? 2,
        'disbursementMode': _disbursementMode,
        'isOldLoan': _isOldLoan,
        if (_isOldLoan) ...{
          'disbursementDate': _disbursementDate,
          if (_firstEmiDate.isNotEmpty) 'firstEmiDate': _firstEmiDate,
          'oldLoanPaidEmis': _paidEmis,
          'oldLoanBookRef': _bookRefCtrl.text.trim(),
        },
        if (_loanType == 'vehicle') ...{
          'vehicleType': _vehicleType,
          'vehicleCondition': _vehicleCondition,
          'brand': _brandCtrl.text.trim(),
          'model': _modelCtrl.text.trim(),
          'regNo': _regNoCtrl.text.trim().toUpperCase(),
          'chassisNo': _chassisCtrl.text.trim().toUpperCase(),
          'engineNo': _engineCtrl.text.trim().toUpperCase(),
        } else ...{
          'pattaNo': _pattaCtrl.text.trim(),
          'marketValue': double.tryParse(_marketValCtrl.text) ?? 0,
        },
      };

      await ApiService.request('/api/loans', method: 'POST', body: body);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) _showSnack(e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height * 0.94;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      height: height,
      decoration: const BoxDecoration(
        color: Color(0xFFF4F7FB),
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 4),
            width: 44,
            height: 4,
            decoration: BoxDecoration(color: const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(99)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 6, 10, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isOldLoan ? 'Old Loan Entry (Book Note)' : 'Create New ${_loanType == 'mortgage' ? 'Mortgage' : 'Vehicle'} Loan',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                      ),
                      Text(
                        const [
                          'Step 1 of 3 · Entry Type & Customer',
                          'Step 2 of 3 · Linkage & Asset Details',
                          'Step 3 of 3 · Loan Terms & Save',
                        ][_step],
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  icon: const Icon(Icons.close, color: Color(0xFF475569)),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: List.generate(3, (i) => Expanded(
                child: Container(
                  height: 4,
                  margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                  decoration: BoxDecoration(
                    color: i <= _step
                        ? (_isOldLoan ? const Color(0xFFD97706) : const Color(0xFF2563EB))
                        : const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              )),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: SingleChildScrollView(
                key: ValueKey(_step),
                padding: EdgeInsets.fromLTRB(18, 4, 18, bottomInset + 20),
                child: _step == 0
                    ? _buildStepCustomer()
                    : (_step == 1 ? _buildStepAsset() : _buildStepTermsAndSummary()),
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(18, 12, 18, MediaQuery.of(context).viewPadding.bottom + 16),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            child: Row(
              children: [
                if (_step > 0) ...[
                  Expanded(
                    flex: 1,
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed: _saving ? null : () => setState(() => _step -= 1),
                        style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                        child: const Text('Back', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _saving ? null : (_step < 2 ? _nextStep : _submit),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isOldLoan ? const Color(0xFFD97706) : const Color(0xFF2563EB),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: _saving
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                          : Text(
                              _step < 2 ? 'Continue' : (_isOldLoan ? 'Save Old Loan Entry' : 'Save & Disburse Loan'),
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepCustomer() {
    final allCustomers = _listOf('customers');
    final q = _customerSearch.trim().toLowerCase();
    final filtered = q.isEmpty
        ? allCustomers
        : allCustomers.where((c) => '${c['fullName'] ?? ''} ${c['phone'] ?? ''} ${c['id'] ?? ''}'.toLowerCase().contains(q)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle('Loan Entry Type'),
        Row(
          children: [
            _pillButton(label: 'New Loan', icon: Icons.bolt_outlined, selected: !_isOldLoan, color: const Color(0xFF2563EB), onTap: () => setState(() => _isOldLoan = false)),
            const SizedBox(width: 8),
            _pillButton(label: 'Old Loan (Book)', icon: Icons.menu_book_outlined, selected: _isOldLoan, color: const Color(0xFFD97706), onTap: () => setState(() => _isOldLoan = true)),
          ],
        ),
        if (_isOldLoan) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFCD34D)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Paper Book / March-April Loan', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF92400E))),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _dateTile('Disbursement', _disbursementDate, () async {
                        final picked = await showDatePicker(context: context, initialDate: DateTime.tryParse(_disbursementDate) ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2030));
                        if (picked != null) {
                          final next = DateTime(picked.year, picked.month + 1, picked.day);
                          setState(() {
                            _disbursementDate = picked.toIso8601String().substring(0, 10);
                            _firstEmiDate = next.toIso8601String().substring(0, 10);
                          });
                        }
                      }),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _dateTile('1st EMI Date', _firstEmiDate.isEmpty ? 'Auto (+1 mo)' : _firstEmiDate, () async {
                        final picked = await showDatePicker(context: context, initialDate: DateTime.tryParse(_firstEmiDate) ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2030));
                        if (picked != null) setState(() => _firstEmiDate = picked.toIso8601String().substring(0, 10));
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _field('Already Paid EMIs', _paidEmisCtrl, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly])),
                    const SizedBox(width: 8),
                    Expanded(child: _field('Book / Note Ref', _bookRefCtrl, hint: 'March Pg 12')),
                  ],
                ),
                const Text('First N EMIs are marked Paid. No Cash/Bank voucher created today.', style: TextStyle(fontSize: 10.5, color: Color(0xFF92400E))),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        _sectionTitle('1. Customer Linkage'),
        Row(
          children: [
            _pillButton(label: 'Existing Customer', icon: Icons.people_outline, selected: _customerMode == 'existing', color: const Color(0xFF2563EB), onTap: () => setState(() => _customerMode = 'existing')),
            const SizedBox(width: 8),
            _pillButton(label: 'New Customer', icon: Icons.person_add_alt_1_outlined, selected: _customerMode == 'new', color: const Color(0xFF059669), onTap: () => setState(() => _customerMode = 'new')),
          ],
        ),
        const SizedBox(height: 10),
        if (_customerMode == 'existing') ...[
          TextField(
            onChanged: (v) => setState(() => _customerSearch = v),
            decoration: InputDecoration(
              hintText: 'Search Customer (ID / Name / Mobile)',
              prefixIcon: const Icon(Icons.search, size: 20),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
            ),
          ),
          const SizedBox(height: 8),
          if (filtered.isEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(13), border: Border.all(color: const Color(0xFFE2E8F0))),
              child: const Text('No customers found. Switch to "New Customer" above to create one inline.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 200),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: filtered.length,
                itemBuilder: (_, i) {
                  final c = filtered[i];
                  final id = c['id'].toString();
                  final selected = _customerId == id;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(13),
                      onTap: () => setState(() => _customerId = id),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: selected ? const Color(0xFFEFF6FF) : Colors.white,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: selected ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0), width: selected ? 1.5 : 1),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(c['fullName']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                                  Text('${c['phone'] ?? ''} · $id', style: const TextStyle(color: Color(0xFF64748B), fontSize: 11)),
                                ],
                              ),
                            ),
                            Icon(selected ? Icons.check_circle : Icons.circle_outlined, color: selected ? const Color(0xFF2563EB) : const Color(0xFFCBD5E1)),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ] else ...[
          _field('Customer Full Name *', _ncNameCtrl, hint: 'Enter full name'),
          _field('Mobile Number (10 digits) *', _ncPhoneCtrl, keyboardType: TextInputType.phone, inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)], hint: '9876543210'),
          Row(
            children: [
              Expanded(child: _field('Aadhaar (12 digits)', _ncAadhaarCtrl, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(12)])),
              const SizedBox(width: 8),
              Expanded(child: _field('PAN', _ncPanCtrl, hint: 'ABCDE1234F')),
            ],
          ),
          Row(
            children: [
              Expanded(child: _field('City', _ncCityCtrl)),
              const SizedBox(width: 8),
              Expanded(child: _field('Area / Place', _ncAreaCtrl)),
            ],
          ),
          _field('Occupation', _ncOccupationCtrl),
          _field('Address', _ncAddressCtrl, maxLines: 2),
        ],
      ],
    );
  }

  Widget _buildStepAsset() {
    final locations = _listOf('locations');
    final agents = _listOf('agents');
    final dealers = _listOf('dealers');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle('2. Branch, Agent & Dealer Linkage'),
        if (locations.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: DropdownButtonFormField<String>(
              initialValue: _locationId.isEmpty ? null : _locationId,
              hint: const Text('Location / Beat'),
              items: locations.map((l) => DropdownMenuItem(value: l['id'].toString(), child: Text('${l['city'] ?? l['place'] ?? ''} · ${l['area'] ?? ''}'))).toList(),
              onChanged: (v) => setState(() => _locationId = v ?? ''),
              decoration: _dropDec('Location / Beat'),
            ),
          ),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _agentId.isEmpty ? null : _agentId,
                hint: const Text('Direct / No Agent'),
                items: agents.map((a) => DropdownMenuItem(value: a['id'].toString(), child: Text(a['fullName']?.toString() ?? ''))).toList(),
                onChanged: (v) => setState(() => _agentId = v ?? ''),
                decoration: _dropDec('Agent'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _dealerId.isEmpty ? null : _dealerId,
                hint: const Text('Direct / No Dealer'),
                items: dealers.map((d) => DropdownMenuItem(value: d['id'].toString(), child: Text(d['showroomName']?.toString() ?? d['name']?.toString() ?? ''))).toList(),
                onChanged: (v) => setState(() => _dealerId = v ?? ''),
                decoration: _dropDec('Dealer / Showroom'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _sectionTitle('3. Loan Type & Asset Details'),
        Row(
          children: [
            _pillButton(label: 'Vehicle Loan', icon: Icons.directions_car_outlined, selected: _loanType == 'vehicle', color: const Color(0xFF2563EB), onTap: () => setState(() => _loanType = 'vehicle')),
            const SizedBox(width: 8),
            _pillButton(label: 'Mortgage Loan', icon: Icons.home_work_outlined, selected: _loanType == 'mortgage', color: const Color(0xFF7C3AED), onTap: () => setState(() => _loanType = 'mortgage')),
          ],
        ),
        const SizedBox(height: 10),
        if (_loanType == 'vehicle') ...[
          Row(
            children: [
              _pillButton(label: 'New Vehicle', icon: Icons.new_releases_outlined, selected: _vehicleCondition == 'NEW', color: const Color(0xFF059669), onTap: () => setState(() => _vehicleCondition = 'NEW')),
              const SizedBox(width: 8),
              _pillButton(label: 'Used Vehicle', icon: Icons.history, selected: _vehicleCondition == 'USED', color: const Color(0xFFD97706), onTap: () => setState(() => _vehicleCondition = 'USED')),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: ['2W', '3W', '4W', 'CV'].map((t) => ChoiceChip(
              label: Text(t, style: TextStyle(fontWeight: FontWeight.w700, color: _vehicleType == t ? Colors.white : const Color(0xFF334155))),
              selected: _vehicleType == t,
              selectedColor: const Color(0xFF4F46E5),
              backgroundColor: Colors.white,
              showCheckmark: false,
              onSelected: (_) => setState(() => _vehicleType = t),
            )).toList(),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _field('Brand', _brandCtrl, hint: 'Honda')),
              const SizedBox(width: 8),
              Expanded(child: _field('Model', _modelCtrl, hint: 'Activa 6G')),
            ],
          ),
          _field('Registration Number', _regNoCtrl, hint: 'TN-78-AB-1234'),
          Row(
            children: [
              Expanded(child: _field('Chassis No', _chassisCtrl)),
              const SizedBox(width: 8),
              Expanded(child: _field('Engine No', _engineCtrl)),
            ],
          ),
        ] else ...[
          _field('Patta Number', _pattaCtrl),
          _field('Property Market Value (₹)', _marketValCtrl, keyboardType: TextInputType.number),
          Row(
            children: [
              _pillButton(label: 'Standard EMI', icon: Icons.calendar_view_month, selected: _repaymentType == 'emi', color: const Color(0xFF2563EB), onTap: () => setState(() => _repaymentType = 'emi')),
              const SizedBox(width: 8),
              _pillButton(label: 'Interest-Only', icon: Icons.percent, selected: _repaymentType == 'interest_only', color: const Color(0xFF7C3AED), onTap: () => setState(() => _repaymentType = 'interest_only')),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildStepTermsAndSummary() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle('4. Financial Terms'),
        _field('Loan Principal (₹) *', _principalCtrl, keyboardType: TextInputType.number, onChanged: (_) => setState(() {})),
        Row(
          children: [
            Expanded(child: _field('Annual Interest %', _rateCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), onChanged: (_) => setState(() {}))),
            const SizedBox(width: 8),
            Expanded(child: _field('Tenure (Months)', _tenureCtrl, keyboardType: TextInputType.number, onChanged: (_) => setState(() {}))),
          ],
        ),
        Row(
          children: [
            Expanded(child: _field('Doc Fee (₹)', _docFeeCtrl, keyboardType: TextInputType.number, onChanged: (_) => setState(() {}))),
            const SizedBox(width: 8),
            Expanded(child: _field('Penalty (${_penaltyType == 'fixed' ? '₹' : '%'})', _penaltyRateCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true))),
          ],
        ),
        Row(
          children: [
            for (final opt in const [('flat', 'Flat'), ('reducing', 'Reducing')])
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: opt.$1 == 'flat' ? 8 : 0),
                  child: ChoiceChip(
                    label: Center(child: Text(opt.$2, style: TextStyle(fontWeight: FontWeight.w700, color: _interestType == opt.$1 ? Colors.white : const Color(0xFF334155)))),
                    selected: _interestType == opt.$1,
                    selectedColor: const Color(0xFF2563EB),
                    backgroundColor: Colors.white,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _interestType = opt.$1),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (final opt in const [('post', 'Post-Interest'), ('pre', 'Pre-Interest')])
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: opt.$1 == 'post' ? 8 : 0),
                  child: ChoiceChip(
                    label: Center(child: Text(opt.$2, style: TextStyle(fontWeight: FontWeight.w700, color: _interestTiming == opt.$1 ? Colors.white : const Color(0xFF334155)))),
                    selected: _interestTiming == opt.$1,
                    selectedColor: const Color(0xFF4F46E5),
                    backgroundColor: Colors.white,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _interestTiming = opt.$1),
                  ),
                ),
              ),
          ],
        ),
        if (!_isOldLoan) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              for (final opt in const [('cash', 'Cash Disb.'), ('bank', 'Bank Disb.')])
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: opt.$1 == 'cash' ? 8 : 0),
                    child: ChoiceChip(
                      label: Center(child: Text(opt.$2, style: TextStyle(fontWeight: FontWeight.w700, color: _disbursementMode == opt.$1 ? Colors.white : const Color(0xFF334155)))),
                      selected: _disbursementMode == opt.$1,
                      selectedColor: const Color(0xFF059669),
                      backgroundColor: Colors.white,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _disbursementMode = opt.$1),
                    ),
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: _isOldLoan ? const [Color(0xFFB45309), Color(0xFFD97706)] : const [Color(0xFF0B3B83), Color(0xFF2563EB)],
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isOldLoan ? 'OLD LOAN SUMMARY' : 'LIVE LOAN SUMMARY',
                style: const TextStyle(color: Color(0xFFE0F2FE), fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1),
              ),
              const SizedBox(height: 4),
              Text('${_fmtInr(_monthlyEmi)} / mo', style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
              const SizedBox(height: 6),
              Text(
                'Principal ${_fmtInr(_principal)} · Interest ${_fmtInr(_totalInterest)} · Total ${_fmtInr(_totalPayable)}',
                style: const TextStyle(color: Color(0xFFDBEAFE), fontSize: 11.5),
              ),
              Text(
                'Net Given: ${_fmtInr(_netDisbursed)} (Doc Fee ${_fmtInr(_docFee)}${_preInterestDeducted > 0 ? ' · Pre-Int ${_fmtInr(_preInterestDeducted)}' : ''})',
                style: const TextStyle(color: Color(0xFFDBEAFE), fontSize: 11),
              ),
              if (_isOldLoan)
                Text(
                  'Paid EMIs: $_paidEmis of $_tenure · Remaining: ${_tenure - _paidEmis}',
                  style: const TextStyle(color: Color(0xFFFEF3C7), fontSize: 11.5, fontWeight: FontWeight.w800),
                ),
            ],
          ),
        ),
      ],
    );
  }

  InputDecoration _dropDec(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
      );

  Widget _sectionTitle(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF334155))),
      );

  Widget _pillButton({required String label, required IconData icon, required bool selected, required Color color, required VoidCallback onTap}) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          height: 44,
          decoration: BoxDecoration(
            color: selected ? color : Colors.white,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: selected ? color : const Color(0xFFCBD5E1)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: selected ? Colors.white : const Color(0xFF475569)),
              const SizedBox(width: 5),
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: selected ? Colors.white : const Color(0xFF334155)))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dateTile(String label, String value, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFFCD34D))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 10, color: Color(0xFF92400E), fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(value, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
            ],
          ),
        ),
      );

  Widget _field(String label, TextEditingController ctrl, {String? hint, int maxLines = 1, TextInputType? keyboardType, List<TextInputFormatter>? inputFormatters, ValueChanged<String>? onChanged}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF334155))),
            const SizedBox(height: 4),
            TextField(
              controller: ctrl,
              maxLines: maxLines,
              keyboardType: keyboardType,
              inputFormatters: inputFormatters,
              onChanged: onChanged,
              decoration: InputDecoration(
                hintText: hint,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
              ),
            ),
          ],
        ),
      );
}
