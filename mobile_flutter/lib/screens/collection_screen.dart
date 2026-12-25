import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
import '../services/offline_queue_service.dart';

class CollectionScreen extends StatefulWidget {
  final Map<String, dynamic> loan;
  final Map<String, dynamic>? customer;
  final VoidCallback onBack;

  const CollectionScreen({
    super.key,
    required this.loan,
    this.customer,
    required this.onBack,
  });

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  late final TextEditingController _amountController;
  final _ptpDateController = TextEditingController();
  final _picker = ImagePicker();

  String _mode = 'upi';
  String? _photoPath;
  bool _submitting = false;
  bool _savingPtp = false;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: (widget.loan['emiAmount'] ?? 0).toString(),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _ptpDateController.dispose();
    super.dispose();
  }

  String get _upiUri {
    final amountVal = double.tryParse(_amountController.text) ?? 0;
    final loanNo = Uri.encodeComponent(widget.loan['loanNo']?.toString() ?? '');
    return 'upi://pay?pa=snehamautofinance@hdfcbank&pn=SNEHAM AUTO FINANCE&am=${amountVal.toStringAsFixed(2)}&cu=INR&tn=$loanNo';
  }

  Future<void> _capturePhoto() async {
    try {
      final img = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 60,
      );
      if (img != null && mounted) {
        setState(() => _photoPath = img.path);
        _showAlert('Photo Captured', 'Ready to attach with receipt or offline queue.');
      }
    } catch (e) {
      if (mounted) _showAlert('Camera Error', e.toString());
    }
  }

  Future<void> _submitReceipt() async {
    final amountVal = double.tryParse(_amountController.text) ?? 0;
    if (amountVal <= 0) {
      _showAlert('Invalid Amount', 'Enter a positive collection amount.');
      return;
    }

    setState(() => _submitting = true);
    final clientUuid = OfflineQueueService.generateClientUuid();
    final payload = <String, dynamic>{
      'loanId': widget.loan['id'],
      'receiptType': 'emi',
      'paymentMode': _mode,
      'amountReceived': amountVal,
      'syncSource': 'mobile_online',
      'clientUuid': clientUuid,
      'client_uuid': clientUuid,
    };

    try {
      final res = await ApiService.request(
        '/api/receipts',
        method: 'POST',
        body: payload,
      );
      final receiptNo = (res['receipt'] as Map<String, dynamic>?)?['receiptNo'] ?? '';
      if (!mounted) return;
      await _showAlert(
        'Receipt Issued',
        '$receiptNo\nReady for Bluetooth thermal printing.',
      );
      widget.onBack();
    } on ApiException catch (error) {
      if (error.statusCode >= 400 && error.statusCode < 500) {
        if (mounted) _showAlert('Receipt Failed', error.message);
        return;
      }
      await OfflineQueueService.enqueue('receipt', payload);
      if (!mounted) return;
      await _showAlert(
        'Saved Offline',
        'Receipt queued locally and will sync when online.',
      );
      widget.onBack();
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _updatePtp() async {
    final ptpDate = _ptpDateController.text.trim();
    if (ptpDate.isEmpty) {
      _showAlert('PTP Date Required', 'Enter YYYY-MM-DD date.');
      return;
    }
    final amountVal = double.tryParse(_amountController.text) ?? 0;
    setState(() => _savingPtp = true);
    try {
      await ApiService.request(
        '/api/followups',
        method: 'POST',
        body: {
          'loanId': widget.loan['id'],
          'channel': 'field_visit',
          'outcome': 'ptp',
          'ptpDate': ptpDate,
          'ptpAmount': amountVal,
        },
      );
      if (mounted) _showAlert('PTP Saved', 'Follow-up scheduled for $ptpDate.');
    } catch (e) {
      if (mounted) _showAlert('PTP Failed', e.toString());
    } finally {
      if (mounted) setState(() => _savingPtp = false);
    }
  }

  Future<void> _launchExternal(String urlString) async {
    final uri = Uri.parse(urlString);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) _showAlert('Action unavailable', 'Could not open $urlString');
    }
  }

  Future<void> _showAlert(String title, String message) {
    return showDialog<void>(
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

  @override
  Widget build(BuildContext context) {
    final bool isMortgage = widget.loan['loanType']?.toString() == 'mortgage';
    final assetMap =
        (isMortgage ? widget.loan['mortgage'] : widget.loan['vehicle']);
    final assetRef = assetMap is Map
        ? (isMortgage ? assetMap['pattaNo'] : assetMap['regNo'])
        : null;
    final phone = widget.customer?['phone']?.toString() ?? '';
    final loanNo = widget.loan['loanNo']?.toString() ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: widget.onBack,
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: const Text('Back to Route'),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF2563EB),
                    textStyle: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1D4ED8).withValues(alpha: 0.06),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      widget.customer?['fullName']?.toString() ??
                          widget.loan['customerId']?.toString() ??
                          'Customer',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$loanNo · ${assetRef ?? widget.loan['loanType'] ?? ''} · EMI ₹${widget.loan['emiAmount'] ?? 0}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Amount Collected (INR)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _amountController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: ['cash', 'upi'].map((m) {
                        final active = _mode == m;
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: m == 'cash' ? 6 : 0,
                              left: m == 'upi' ? 6 : 0,
                            ),
                            child: OutlinedButton(
                              onPressed: () => setState(() => _mode = m),
                              style: OutlinedButton.styleFrom(
                                backgroundColor: active
                                    ? const Color(0xFFEFF6FF)
                                    : Colors.white,
                                side: BorderSide(
                                  color: active
                                      ? const Color(0xFF2563EB)
                                      : const Color(0xFFCBD5E1),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                              ),
                              child: Text(
                                m.toUpperCase(),
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: active
                                      ? const Color(0xFF2563EB)
                                      : const Color(0xFF475569),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    if (_mode == 'upi') ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0F9FF),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          children: [
                            QrImageView(
                              data: _upiUri,
                              version: QrVersions.auto,
                              size: 140,
                              backgroundColor: Colors.white,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Scan UPI QR for ₹${_amountController.text}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF0369A1),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 46,
                      child: ElevatedButton(
                        onPressed: _submitting ? null : _submitReceipt,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF059669),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          _submitting
                              ? 'Submitting…'
                              : 'Issue Receipt & Thermal Print',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: phone.isEmpty
                                ? null
                                : () => _launchExternal('tel:$phone'),
                            child: const Text('Call',
                                style: TextStyle(fontSize: 12)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: phone.isEmpty
                                ? null
                                : () => _launchExternal(
                                    'https://wa.me/91$phone?text=${Uri.encodeComponent('SNEHAM AUTO FINANCE EMI Reminder for $loanNo')}'),
                            child: const Text('WhatsApp',
                                style: TextStyle(fontSize: 12)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _capturePhoto,
                            child: Text(
                              _photoPath != null ? 'Retake' : 'Photo',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Update PTP Date (YYYY-MM-DD)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _ptpDateController,
                            decoration: InputDecoration(
                              hintText: '2026-12-24',
                              filled: true,
                              fillColor: const Color(0xFFF8FAFC),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide:
                                    const BorderSide(color: Color(0xFFCBD5E1)),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: _savingPtp ? null : _updatePtp,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2563EB),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Text(_savingPtp ? 'Saving…' : 'Save PTP'),
                        ),
                      ],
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
}
