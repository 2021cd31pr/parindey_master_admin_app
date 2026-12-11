import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/admin_provider.dart';
import '../theme/app_theme.dart';
import 'image_input_section.dart';

class AddRestaurantDialog extends StatefulWidget {
  final String cityId;
  const AddRestaurantDialog({super.key, required this.cityId});

  @override
  State<AddRestaurantDialog> createState() => _AddRestaurantDialogState();
}

class _AddRestaurantDialogState extends State<AddRestaurantDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _imageUrlController = TextEditingController();
  AutovalidateMode _autoValidateMode = AutovalidateMode.disabled;

  String _name = '';
  String _description = '';
  String _address = '';
  double _latitude = 18.9220;
  double _longitude = 72.8347;
  String _foodLicenseNumber = '';
  double? _competitorCommissionPercent;
  String _ownerFullName = '';
  String _ownerPhone = '';
  String _ownerUsername = '';
  String _ownerPassword = '';
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isUploadingImage = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _passwordController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isUploadingImage) return;
    setState(() {
      _autoValidateMode = AutovalidateMode.onUserInteraction;
    });

    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      String cleanImageUrl = _imageUrlController.text.trim();
      if (cleanImageUrl.isEmpty) {
        cleanImageUrl = 'https://picsum.photos/400/300';
      } else if (cleanImageUrl.length > 450) {
        cleanImageUrl = cleanImageUrl.substring(0, 450);
      }

      String cleanDescription = _description.trim();
      if (cleanDescription.length > 450) {
        cleanDescription = cleanDescription.substring(0, 450);
      }

      String cleanAddress = _address.trim();
      if (cleanAddress.length > 450) {
        cleanAddress = cleanAddress.substring(0, 450);
      }

      setState(() => _isSubmitting = true);
      try {
        await Provider.of<AdminProvider>(context, listen: false).addRestaurant(
          cityId: widget.cityId,
          name: _name,
          description: cleanDescription,
          address: cleanAddress,
          latitude: _latitude,
          longitude: _longitude,
          foodLicenseNumber: _foodLicenseNumber,
          imageUrl: cleanImageUrl,
          ownerUsername: _ownerUsername,
          ownerPassword: _ownerPassword,
          ownerPhone: _ownerPhone,
          ownerFullName: _ownerFullName,
          competitorCommissionPercent: _competitorCommissionPercent,
        );
        if (mounted) Navigator.of(context).pop();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error adding restaurant: $e'),
              backgroundColor: AppTheme.errorText,
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isSubmitting = false);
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
          width: 520,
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
                      const Row(
                        children: [
                          Icon(Icons.restaurant, color: AppTheme.primaryAccent, size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Add Restaurant & Owner Credentials',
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

                  const Text(
                    'Restaurant Info',
                    style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 10),

                  // Name
                  TextFormField(
                    decoration: InputDecoration(
                      labelText: 'Restaurant Name*',
                      hintText: 'e.g. Spice Hub',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Restaurant name is required';
                      if (v.trim().length < 2) return 'Must be at least 2 characters';
                      return null;
                    },
                    onSaved: (v) => _name = v!.trim(),
                  ),
                  const SizedBox(height: 12),

                  // Description
                  TextFormField(
                    decoration: InputDecoration(
                      labelText: 'Description (Optional)',
                      hintText: 'Authentic Indian Food',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                    maxLines: 2,
                    onSaved: (v) => _description = v?.trim() ?? '',
                  ),
                  const SizedBox(height: 12),

                  // Address
                  TextFormField(
                    decoration: InputDecoration(
                      labelText: 'Street Address*',
                      hintText: '123 Marine Drive',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Address is required';
                      if (v.trim().length < 5) return 'Address must be at least 5 characters';
                      return null;
                    },
                    onSaved: (v) => _address = v!.trim(),
                  ),
                  const SizedBox(height: 12),

                  // Coordinates Row
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          initialValue: '18.9220',
                          decoration: InputDecoration(
                            labelText: 'Latitude*',
                            hintText: '18.9220',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          ),
                          keyboardType: TextInputType.number,
                          validator: (v) {
                            final val = double.tryParse(v ?? '');
                            if (val == null) return 'Invalid lat';
                            if (val < -90 || val > 90) return 'Must be -90 to 90';
                            return null;
                          },
                          onSaved: (v) => _latitude = double.tryParse(v ?? '') ?? 18.9220,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          initialValue: '72.8347',
                          decoration: InputDecoration(
                            labelText: 'Longitude*',
                            hintText: '72.8347',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          ),
                          keyboardType: TextInputType.number,
                          validator: (v) {
                            final val = double.tryParse(v ?? '');
                            if (val == null) return 'Invalid lng';
                            if (val < -180 || val > 180) return 'Must be -180 to 180';
                            return null;
                          },
                          onSaved: (v) => _longitude = double.tryParse(v ?? '') ?? 72.8347,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // FSSAI License & Image URL
                  TextFormField(
                    decoration: InputDecoration(
                      labelText: 'FSSAI License Number (Optional)',
                      hintText: 'FSSAI-12345678',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                    onSaved: (v) => _foodLicenseNumber = v?.trim() ?? '',
                  ),
                  const SizedBox(height: 12),

                  AdminImageInputSection(
                    controller: _imageUrlController,
                    label: 'Restaurant Image (Optional)',
                    urlHint: 'https://images.unsplash.com/photo...',
                    onUploadingChanged: (uploading) => setState(() => _isUploadingImage = uploading),
                  ),
                  const SizedBox(height: 12),

                  // Optional Competitor Commission Override
                  TextFormField(
                    decoration: InputDecoration(
                      labelText: 'Swiggy/Zomato Rate % Override (Optional)',
                      hintText: 'e.g. 30.0 (leave empty for admin default 28%)',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                    onSaved: (v) => _competitorCommissionPercent = double.tryParse(v?.trim() ?? ''),
                  ),

                  const Divider(color: AppTheme.borderLight, height: 28),
                  const Text(
                    'Owner Login Credentials',
                    style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 10),

                  // Owner Full Name
                  TextFormField(
                    decoration: InputDecoration(
                      labelText: 'Owner Full Name*',
                      hintText: 'Ramesh Kumar',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Owner name is required';
                      if (v.trim().length < 2) return 'Must be at least 2 characters';
                      return null;
                    },
                    onSaved: (v) => _ownerFullName = v!.trim(),
                  ),
                  const SizedBox(height: 12),

                  // Owner Phone
                  TextFormField(
                    decoration: InputDecoration(
                      labelText: 'Owner Phone Number*',
                      hintText: '+919876543210',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                    keyboardType: TextInputType.phone,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Phone number is required';
                      if (v.trim().length < 10) return 'Must be at least 10 digits';
                      return null;
                    },
                    onSaved: (v) => _ownerPhone = v!.trim(),
                  ),
                  const SizedBox(height: 12),

                  // Owner Username
                  TextFormField(
                    decoration: InputDecoration(
                      labelText: 'Owner Username*',
                      hintText: 'spicehub_manager',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Username is required';
                      if (v.trim().length < 3) return 'Username must be at least 3 characters';
                      if (!RegExp(r"^[a-zA-Z0-9_]+$").hasMatch(v.trim())) {
                        return 'Only letters, numbers, and underscores allowed';
                      }
                      return null;
                    },
                    onSaved: (v) => _ownerUsername = v!.trim(),
                  ),
                  const SizedBox(height: 12),

                  // Owner Password with Eye Icon
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Owner Password*',
                      hintText: 'ManagerPassword@123',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword ? Icons.visibility_off : Icons.visibility,
                          color: AppTheme.textSecondary,
                          size: 20,
                        ),
                        onPressed: () {
                          setState(() => _obscurePassword = !_obscurePassword);
                        },
                      ),
                    ),
                    buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Password is required';
                      if (v.trim().length < 6) return 'Password must be at least 6 characters';
                      return null;
                    },
                    onSaved: (v) => _ownerPassword = v!.trim(),
                  ),
                  const SizedBox(height: 12),

                  // Confirm Password Field with Eye Icon & Match Validation
                  TextFormField(
                    obscureText: _obscureConfirmPassword,
                    decoration: InputDecoration(
                      labelText: 'Confirm Password*',
                      hintText: 'Re-enter owner password',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureConfirmPassword ? Icons.visibility_off : Icons.visibility,
                          color: AppTheme.textSecondary,
                          size: 20,
                        ),
                        onPressed: () {
                          setState(() => _obscureConfirmPassword = !_obscureConfirmPassword);
                        },
                      ),
                    ),
                    buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Please confirm password';
                      if (v.trim() != _passwordController.text.trim()) {
                        return 'Passwords do not match';
                      }
                      return null;
                    },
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
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: (_isSubmitting || _isUploadingImage) ? null : () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryAccent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: (_isSubmitting || _isUploadingImage) ? null : _submit,
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Text('Add Restaurant', style: TextStyle(fontWeight: FontWeight.bold)),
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
