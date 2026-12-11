import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/restaurant.dart';
import '../models/restaurant_credentials.dart';
import '../providers/admin_provider.dart';
import '../theme/app_theme.dart';

class ManageCredentialsDialog extends StatefulWidget {
  final Restaurant restaurant;
  final ValueChanged<RestaurantCredentials>? onSaved;

  const ManageCredentialsDialog({
    super.key,
    required this.restaurant,
    this.onSaved,
  });

  @override
  State<ManageCredentialsDialog> createState() => _ManageCredentialsDialogState();
}

class _ManageCredentialsDialogState extends State<ManageCredentialsDialog> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _fullNameController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  bool _obscureCurrentPassword = true;
  bool _obscureNewPassword = false;
  bool _accountActive = true;
  String? _loadError;
  String? _saveError;
  RestaurantCredentials? _credentials;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCredentials();
    });
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _fullNameController.dispose();
    super.dispose();
  }

  Future<void> _loadCredentials() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
      _saveError = null;
    });

    try {
      final provider = Provider.of<AdminProvider>(context, listen: false);
      final creds = await provider.fetchRestaurantCredentials(widget.restaurant.id);
      if (!mounted) return;

      setState(() {
        _credentials = creds;
        _usernameController.text = creds.ownerUsername.isNotEmpty
            ? creds.ownerUsername
            : _suggestUsername(widget.restaurant.name);
        _passwordController.text = creds.assignedPassword;
        _phoneController.text = creds.ownerPhone;
        _fullNameController.text = creds.ownerFullName.isNotEmpty
            ? creds.ownerFullName
            : '${widget.restaurant.name} Owner';
        _accountActive = creds.hasAccount ? creds.accountActive : true;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  String _suggestUsername(String restaurantName) {
    final cleaned = restaurantName.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toLowerCase();
    final suffix = Random().nextInt(899) + 100;
    return cleaned.isNotEmpty ? '${cleaned}_$suffix' : 'owner_$suffix';
  }

  void _generatePassword() {
    final suffix = Random().nextInt(8999) + 1000;
    setState(() {
      _passwordController.text = 'Parindey@$suffix';
      _obscureNewPassword = false;
      _saveError = null;
    });
  }

  void _copyText(String label, String value) {
    if (value.isEmpty) return;
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copied to clipboard'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _submit() async {
    setState(() => _saveError = null);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final provider = Provider.of<AdminProvider>(context, listen: false);
      final updated = await provider.updateRestaurantCredentials(
        restaurantId: widget.restaurant.id,
        ownerUsername: _usernameController.text.trim(),
        assignedPassword: _passwordController.text.trim().isNotEmpty
            ? _passwordController.text.trim()
            : null,
        ownerPhone: _phoneController.text.trim(),
        ownerFullName: _fullNameController.text.trim(),
        active: _accountActive,
      );
      if (!mounted) return;
      widget.onSaved?.call(updated);
      Navigator.of(context).pop(updated);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final creds = _credentials;
    final hasAccount = creds?.hasAccount ?? false;
    final storedPassword = creds?.assignedPassword ?? '';

    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 0,
        backgroundColor: AppTheme.surfaceColor,
        child: Container(
          width: 480,
          padding: const EdgeInsets.all(20),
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
                          const Icon(Icons.vpn_key_outlined, color: AppTheme.primaryAccent, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Owner Login Credentials',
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
                      onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                Text(
                  widget.restaurant.name,
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                ),
                const Divider(color: AppTheme.borderLight, height: 20),

                if (_isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: CircularProgressIndicator(color: AppTheme.primaryAccent),
                    ),
                  )
                else if (_loadError != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.errorBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppTheme.errorText.withValues(alpha: 0.3)),
                        ),
                        child: Text(
                          _loadError!,
                          style: const TextStyle(color: AppTheme.errorText, fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          OutlinedButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Close'),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryAccent,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: _loadCredentials,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ],
                  )
                else
                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Current Credentials Summary Box
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: hasAccount ? AppTheme.surfaceElevated : AppTheme.warningBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppTheme.borderLight),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    hasAccount ? 'SAVED LOGIN DETAILS' : 'NO OWNER ACCOUNT LINKED YET',
                                    style: TextStyle(
                                      color: hasAccount ? AppTheme.textSecondary : AppTheme.warningText,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: !hasAccount
                                          ? AppTheme.warningBg
                                          : (creds!.accountActive ? AppTheme.successBg : AppTheme.errorBg),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      !hasAccount
                                          ? 'UNASSIGNED'
                                          : (creds!.accountActive ? 'ACTIVE' : 'DISABLED'),
                                      style: TextStyle(
                                        color: !hasAccount
                                            ? AppTheme.warningText
                                            : (creds!.accountActive ? AppTheme.successText : AppTheme.errorText),
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (hasAccount) ...[
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Username: ${creds!.ownerUsername}',
                                        style: const TextStyle(
                                          color: AppTheme.textPrimary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(Icons.copy, size: 15, color: AppTheme.textSecondary),
                                      tooltip: 'Copy username',
                                      onPressed: () => _copyText('Username', creds.ownerUsername),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        storedPassword.isNotEmpty
                                            ? 'Password: ${_obscureCurrentPassword ? '•' * storedPassword.length : storedPassword}'
                                            : 'Password: Not stored (set a new one below)',
                                        style: const TextStyle(
                                          color: AppTheme.textPrimary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    if (storedPassword.isNotEmpty) ...[
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        icon: Icon(
                                          _obscureCurrentPassword ? Icons.visibility : Icons.visibility_off,
                                          size: 16,
                                          color: AppTheme.textSecondary,
                                        ),
                                        tooltip: _obscureCurrentPassword ? 'Show password' : 'Hide password',
                                        onPressed: () => setState(() => _obscureCurrentPassword = !_obscureCurrentPassword),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        icon: const Icon(Icons.copy, size: 15, color: AppTheme.textSecondary),
                                        tooltip: 'Copy password',
                                        onPressed: () => _copyText('Password', storedPassword),
                                      ),
                                    ],
                                  ],
                                ),
                              ] else
                                const Padding(
                                  padding: EdgeInsets.only(top: 6),
                                  child: Text(
                                    'Fill in the fields below and save to create login credentials for this hotel owner.',
                                    style: TextStyle(color: AppTheme.warningText, fontSize: 11),
                                  ),
                                ),
                            ],
                          ),
                        ),

                        if (_saveError != null)
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppTheme.errorBg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppTheme.errorText.withValues(alpha: 0.3)),
                            ),
                            child: Text(
                              _saveError!,
                              style: const TextStyle(color: AppTheme.errorText, fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ),

                        TextFormField(
                          controller: _usernameController,
                          decoration: InputDecoration(
                            labelText: 'Owner Login Username*',
                            prefixIcon: const Icon(Icons.account_circle_outlined, size: 18),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          ),
                          validator: (v) {
                            final trimmed = v?.trim() ?? '';
                            if (trimmed.isEmpty) return 'Username is required';
                            if (trimmed.length < 3) return 'Must be at least 3 characters';
                            if (trimmed.contains(' ')) return 'Spaces are not allowed in username';
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),

                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _passwordController,
                                obscureText: _obscureNewPassword,
                                decoration: InputDecoration(
                                  labelText: hasAccount
                                      ? 'Assigned / New Password'
                                      : 'Assigned Password*',
                                  hintText: hasAccount
                                      ? 'Leave blank to keep existing'
                                      : 'Min 6 characters',
                                  prefixIcon: const Icon(Icons.lock_outline, size: 18),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscureNewPassword ? Icons.visibility : Icons.visibility_off,
                                      size: 18,
                                    ),
                                    onPressed: () => setState(() => _obscureNewPassword = !_obscureNewPassword),
                                  ),
                                ),
                                validator: (v) {
                                  final trimmed = v?.trim() ?? '';
                                  if (!hasAccount && trimmed.isEmpty) {
                                    return 'Password is required for new owner account';
                                  }
                                  if (trimmed.isNotEmpty && trimmed.length < 6) {
                                    return 'Password must be at least 6 characters';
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
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                                  foregroundColor: AppTheme.primaryAccent,
                                  side: const BorderSide(color: AppTheme.primaryAccent),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                onPressed: _generatePassword,
                                child: const Text('Generate', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        TextFormField(
                          controller: _fullNameController,
                          decoration: InputDecoration(
                            labelText: 'Owner Full Name',
                            prefixIcon: const Icon(Icons.person_outline, size: 18),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          ),
                        ),
                        const SizedBox(height: 12),

                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: InputDecoration(
                            labelText: 'Owner Phone',
                            prefixIcon: const Icon(Icons.phone_outlined, size: 18),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          ),
                        ),
                        const SizedBox(height: 10),

                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Owner Account Active',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                          ),
                          subtitle: const Text(
                            'Allow owner to log in to Restaurant Partner app',
                            style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                          ),
                          activeThumbColor: AppTheme.successText,
                          value: _accountActive,
                          onChanged: _isSaving ? null : (val) => setState(() => _accountActive = val),
                        ),
                        const SizedBox(height: 14),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.textSecondary,
                                side: const BorderSide(color: AppTheme.borderLight),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                              child: const Text('Cancel'),
                            ),
                            const SizedBox(width: 10),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.primaryAccent,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: _isSaving ? null : _submit,
                              child: _isSaving
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Text('Save Credentials', style: TextStyle(fontWeight: FontWeight.bold)),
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
      ),
    );
  }
}
