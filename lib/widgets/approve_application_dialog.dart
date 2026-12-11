import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../models/restaurant_application.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class ApproveApplicationDialog extends StatefulWidget {
  final RestaurantApplication application;
  final VoidCallback onApproved;

  const ApproveApplicationDialog({
    super.key,
    required this.application,
    required this.onApproved,
  });

  @override
  State<ApproveApplicationDialog> createState() => _ApproveApplicationDialogState();
}

class _ApproveApplicationDialogState extends State<ApproveApplicationDialog> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();

  late TextEditingController _usernameController;
  late TextEditingController _passwordController;
  late TextEditingController _notesController;

  AutovalidateMode _autoValidateMode = AutovalidateMode.disabled;
  bool _obscurePassword = false;
  bool _isSubmitting = false;
  String? _conflictErrorMsg;

  @override
  void initState() {
    super.initState();
    final cleanName = widget.application.restaurantName.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toLowerCase();
    final randomSuffix = Random().nextInt(899) + 100;
    final initialUsername = cleanName.isNotEmpty
        ? '${cleanName}_$randomSuffix'
        : 'partner_${widget.application.id.substring(0, min(4, widget.application.id.length))}_$randomSuffix';

    _usernameController = TextEditingController(text: initialUsername);
    _passwordController = TextEditingController(text: 'Partner@123');
    _notesController = TextEditingController(text: 'Verified FSSAI license and storefront image');
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _generateUniqueUsername() {
    final cleanName = widget.application.restaurantName.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toLowerCase();
    final randomSuffix = Random().nextInt(8999) + 1000;
    final newUsername = cleanName.isNotEmpty ? '${cleanName}_$randomSuffix' : 'partner_$randomSuffix';
    setState(() {
      _usernameController.text = newUsername;
      _conflictErrorMsg = null;
    });
  }

  Future<void> _submit() async {
    setState(() {
      _autoValidateMode = AutovalidateMode.onUserInteraction;
      _conflictErrorMsg = null;
    });

    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      setState(() => _isSubmitting = true);

      final usernameToSubmit = _usernameController.text.trim();
      final passwordToSubmit = _passwordController.text.trim();
      final notesToSubmit = _notesController.text.trim();

      try {
        await _apiService.approveRestaurantApplication(
          applicationId: widget.application.id,
          assignedUsername: usernameToSubmit,
          assignedPassword: passwordToSubmit,
          adminNotes: notesToSubmit,
          fullApplication: widget.application,
        );
        if (mounted) {
          widget.onApproved();
          Navigator.of(context).pop(true);
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _isSubmitting = false;
            if (e.toString().contains('409') || e.toString().contains('already exist')) {
              _conflictErrorMsg = 'Username "$usernameToSubmit" already exists (409 Conflict). Click "Auto Unique" for a new username.';
              _generateUniqueUsername();
            } else {
              _conflictErrorMsg = e.toString();
            }
          });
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
          width: 460,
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
                      const Expanded(
                        child: Row(
                          children: [
                            Icon(Icons.check_circle_outline, color: AppTheme.successText, size: 22),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Approve & Create Account',
                                style: TextStyle(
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

                  if (_conflictErrorMsg != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.errorBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.errorText.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline, color: AppTheme.errorText, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _conflictErrorMsg!,
                              style: const TextStyle(color: AppTheme.errorText, fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),

                  Text(
                    'Assign Owner Credentials for ${widget.application.restaurantName}:',
                    style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 14),

                  // Assigned Username Row with Auto Unique button
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _usernameController,
                          decoration: InputDecoration(
                            labelText: 'Assigned Username*',
                            hintText: 'royalbiryani_101',
                            prefixIcon: const Icon(Icons.account_circle_outlined, size: 18, color: AppTheme.textSecondary),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          ),
                          buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return 'Username is required';
                            if (v.trim().length < 3) return 'Must be at least 3 characters';
                            if (!RegExp(r"^[a-zA-Z0-9_]+$").hasMatch(v.trim())) {
                              return 'Only letters, numbers, and underscores allowed';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
                            foregroundColor: AppTheme.primaryAccent,
                            side: const BorderSide(color: AppTheme.primaryAccent),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: _generateUniqueUsername,
                          child: const Text('Auto Unique', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Assigned Password with Eye Icon
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Assigned Password*',
                      hintText: 'Partner@123',
                      prefixIcon: const Icon(Icons.lock_outline, size: 18, color: AppTheme.textSecondary),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword ? Icons.visibility_off : Icons.visibility,
                          color: AppTheme.textSecondary,
                          size: 20,
                        ),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                    buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Password is required';
                      if (v.trim().length < 6) return 'Must be at least 6 characters';
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  // Verification Notes
                  TextFormField(
                    controller: _notesController,
                    decoration: InputDecoration(
                      labelText: 'Admin Verification Notes',
                      hintText: 'Verified FSSAI license & storefront image',
                      prefixIcon: const Icon(Icons.note_alt_outlined, size: 18, color: AppTheme.textSecondary),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                  ),
                  const SizedBox(height: 20),

                  // Action Buttons (Responsive Layout prevents RenderFlex overflow)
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
                          label: const Text(
                            'Approve & Activate',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                            overflow: TextOverflow.ellipsis,
                          ),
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
