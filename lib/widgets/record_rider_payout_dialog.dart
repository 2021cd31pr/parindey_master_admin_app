import 'dart:ui';
import 'package:flutter/material.dart';
import '../models/rider_accounting.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class RecordRiderPayoutDialog extends StatefulWidget {
  final RiderAccountingItem rider;
  final VoidCallback onPayoutRecorded;

  const RecordRiderPayoutDialog({
    super.key,
    required this.rider,
    required this.onPayoutRecorded,
  });

  @override
  State<RecordRiderPayoutDialog> createState() => _RecordRiderPayoutDialogState();
}

class _RecordRiderPayoutDialogState extends State<RecordRiderPayoutDialog> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();
  AutovalidateMode _autoValidateMode = AutovalidateMode.disabled;

  late TextEditingController _amountController;
  final TextEditingController _refController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  String _paymentMode = 'UPI'; // 'UPI', 'CASH', 'BANK_TRANSFER'
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final defaultAmt = widget.rider.lifetimePendingAmountToGive > 0
        ? widget.rider.lifetimePendingAmountToGive
        : 0.0;
    _amountController = TextEditingController(text: defaultAmt.toStringAsFixed(2));
  }

  @override
  void dispose() {
    _amountController.dispose();
    _refController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _autoValidateMode = AutovalidateMode.onUserInteraction;
    });

    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      setState(() => _isSubmitting = true);

      final amount = double.tryParse(_amountController.text.trim()) ?? 0.0;
      final refNum = _refController.text.trim();
      final notes = _notesController.text.trim();

      try {
        await _apiService.recordRiderPayout(
          partnerId: widget.rider.deliveryPartnerId,
          amount: amount,
          paymentMode: _paymentMode,
          referenceNumber: refNum.isNotEmpty ? refNum : null,
          notes: notes.isNotEmpty ? notes : null,
        );

        if (mounted) {
          widget.onPayoutRecorded();
          Navigator.of(context).pop(true);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Recorded ₹${amount.toStringAsFixed(2)} payout to ${widget.rider.name}!'),
              backgroundColor: AppTheme.successText,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isSubmitting = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Payout recording failed: $e'),
              backgroundColor: AppTheme.errorText,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 0,
        backgroundColor: AppTheme.surfaceColor,
        child: Container(
          width: 440,
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            autovalidateMode: _autoValidateMode,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            const Icon(Icons.payments, color: AppTheme.successText, size: 22),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Pay Rider / Settle Balance',
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: AppTheme.textSecondary, size: 20),
                        onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(false),
                      ),
                    ],
                  ),
                  const Divider(color: AppTheme.borderLight, height: 20),

                  // Rider Summary Card
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.borderLight),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.rider.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        Text('📞 ${widget.rider.phone} • ${widget.rider.cityName}', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Earned: ₹${widget.rider.lifetimeEarnedPayout.toStringAsFixed(0)}', style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
                            Text('Paid: ₹${widget.rider.lifetimePaidToRider.toStringAsFixed(0)}', style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
                            Text(
                              'To Give: ₹${widget.rider.lifetimePendingAmountToGive.toStringAsFixed(2)}',
                              style: const TextStyle(fontSize: 11, color: AppTheme.errorText, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Payout Amount Input
                  TextFormField(
                    controller: _amountController,
                    decoration: InputDecoration(
                      labelText: 'Payout Amount (₹)*',
                      prefixIcon: const Icon(Icons.currency_rupee, size: 18, color: AppTheme.primaryAccent),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                    validator: (v) {
                      final val = double.tryParse(v ?? '');
                      if (val == null || val <= 0) return 'Enter a valid amount (> 0)';
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  // Payment Mode Dropdown
                  DropdownButtonFormField<String>(
                    initialValue: _paymentMode,
                    decoration: InputDecoration(
                      labelText: 'Payment Mode*',
                      prefixIcon: const Icon(Icons.account_balance_wallet, size: 18, color: AppTheme.textSecondary),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'UPI', child: Text('UPI / GooglePay / PhonePe', style: TextStyle(fontSize: 13))),
                      DropdownMenuItem(value: 'CASH', child: Text('Cash in Hand', style: TextStyle(fontSize: 13))),
                      DropdownMenuItem(value: 'BANK_TRANSFER', child: Text('Bank Transfer / NEFT / IMPS', style: TextStyle(fontSize: 13))),
                    ],
                    onChanged: (v) => setState(() => _paymentMode = v ?? 'UPI'),
                  ),
                  const SizedBox(height: 14),

                  // Reference / UTR Number
                  TextFormField(
                    controller: _refController,
                    decoration: InputDecoration(
                      labelText: 'UTR / Reference Number (Optional)',
                      hintText: 'e.g. UTR123456789',
                      prefixIcon: const Icon(Icons.tag, size: 18, color: AppTheme.textSecondary),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                  ),
                  const SizedBox(height: 14),

                  // Notes
                  TextFormField(
                    controller: _notesController,
                    decoration: InputDecoration(
                      labelText: 'Payout Notes (Optional)',
                      hintText: 'e.g. Weekly settlement payout',
                      prefixIcon: const Icon(Icons.note_alt_outlined, size: 18, color: AppTheme.textSecondary),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                  ),
                  const SizedBox(height: 20),

                  // Action Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.textSecondary,
                          side: const BorderSide(color: AppTheme.borderLight),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(false),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.successText,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: _isSubmitting ? null : _submit,
                          icon: _isSubmitting
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.check, size: 16),
                          label: const Text('Record Payment', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12), overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
