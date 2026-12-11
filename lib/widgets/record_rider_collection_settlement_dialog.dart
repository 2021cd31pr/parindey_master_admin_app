import 'dart:ui';

import 'package:flutter/material.dart';

import '../models/delivery_partner.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class RecordRiderCollectionSettlementDialog extends StatefulWidget {
  final DeliveryPartner partner;
  final Future<void> Function() onSettlementRecorded;

  const RecordRiderCollectionSettlementDialog({
    super.key,
    required this.partner,
    required this.onSettlementRecorded,
  });

  @override
  State<RecordRiderCollectionSettlementDialog> createState() =>
      _RecordRiderCollectionSettlementDialogState();
}

class _RecordRiderCollectionSettlementDialogState
    extends State<RecordRiderCollectionSettlementDialog> {
  final ApiService _apiService = ApiService();
  final TextEditingController _referenceController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _referenceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final amount = widget.partner.collectionBalance;
    if (amount <= 0) return;

    setState(() => _isSubmitting = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _apiService.recordRiderCollectionSettlement(
        partnerId: widget.partner.id,
        amount: amount,
        referenceNumber: _referenceController.text,
        notes: _notesController.text,
      );
      await widget.onSettlementRecorded();
      if (!mounted) return;
      Navigator.of(context).pop(true);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '₹${amount.toStringAsFixed(2)} collection settled for ${widget.partner.name}.',
          ),
          backgroundColor: AppTheme.successText,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        messenger.showSnackBar(
          SnackBar(
            content: Text('Settlement failed: $e'),
            backgroundColor: AppTheme.errorText,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
      child: Dialog(
        backgroundColor: AppTheme.surfaceColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: SizedBox(
          width: 440,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Settle collection • ${widget.partner.name}',
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.partner.phone,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    initialValue:
                        '₹${widget.partner.collectionBalance.toStringAsFixed(2)}',
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Full outstanding collection',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _referenceController,
                    decoration: const InputDecoration(
                      labelText: 'Settlement reference (optional)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _notesController,
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Notes (optional)',
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: _isSubmitting
                            ? null
                            : () => Navigator.of(context).pop(false),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: _isSubmitting ? null : _submit,
                        icon: _isSubmitting
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.check, size: 16),
                        label: const Text('Confirm settlement'),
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
