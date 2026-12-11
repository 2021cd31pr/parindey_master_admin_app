import 'dart:ui';
import 'package:flutter/material.dart';
import '../models/restaurant_application.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class RejectApplicationDialog extends StatefulWidget {
  final RestaurantApplication application;
  final VoidCallback onRejected;

  const RejectApplicationDialog({
    super.key,
    required this.application,
    required this.onRejected,
  });

  @override
  State<RejectApplicationDialog> createState() => _RejectApplicationDialogState();
}

class _RejectApplicationDialogState extends State<RejectApplicationDialog> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();
  AutovalidateMode _autoValidateMode = AutovalidateMode.disabled;

  String _rejectionReason = '';
  bool _isSubmitting = false;

  Future<void> _submit() async {
    setState(() {
      _autoValidateMode = AutovalidateMode.onUserInteraction;
    });

    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      setState(() => _isSubmitting = true);

      try {
        await _apiService.rejectRestaurantApplication(
          applicationId: widget.application.id,
          rejectionReason: _rejectionReason,
        );
        if (mounted) {
          Navigator.of(context).pop();
          widget.onRejected();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Application for ${widget.application.restaurantName} REJECTED.'),
              backgroundColor: AppTheme.errorText,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isSubmitting = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Rejection Error: $e'),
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.cancel_outlined, color: AppTheme.errorText, size: 22),
                        SizedBox(width: 8),
                        Text(
                          'Reject Application',
                          style: TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: AppTheme.textSecondary, size: 20),
                      onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const Divider(color: AppTheme.borderLight, height: 20),

                Text(
                  'Rejecting ${widget.application.restaurantName}. Please state the reason:',
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                ),
                const SizedBox(height: 12),

                TextFormField(
                  decoration: InputDecoration(
                    labelText: 'Rejection Reason*',
                    hintText: 'e.g. Invalid FSSAI license number provided.',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                  maxLines: 3,
                  buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Rejection reason is required';
                    if (v.trim().length < 5) return 'Must be at least 5 characters';
                    return null;
                  },
                  onSaved: (v) => _rejectionReason = v!.trim(),
                ),
                const SizedBox(height: 20),

                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.textSecondary,
                        side: const BorderSide(color: AppTheme.borderLight),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.errorText,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: _isSubmitting ? null : _submit,
                      icon: _isSubmitting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.block, size: 16),
                      label: const Text('Confirm Rejection', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
