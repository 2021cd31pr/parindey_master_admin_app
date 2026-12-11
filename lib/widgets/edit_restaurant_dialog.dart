import 'dart:ui';
import 'package:flutter/material.dart';
import '../models/restaurant.dart';
import '../theme/app_theme.dart';
import 'image_input_section.dart';

typedef OnSaveCallback = Future<void> Function(Map<String, dynamic> updatedData);

class EditRestaurantDialog extends StatefulWidget {
  final Restaurant restaurant;
  final OnSaveCallback onSave;

  const EditRestaurantDialog({
    super.key,
    required this.restaurant,
    required this.onSave,
  });

  @override
  State<EditRestaurantDialog> createState() => _EditRestaurantDialogState();
}

class _EditRestaurantDialogState extends State<EditRestaurantDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _imageUrlController = TextEditingController();
  AutovalidateMode _autoValidateMode = AutovalidateMode.disabled;

  late String _name;
  late String _description;
  late String _address;
  late String _foodLicenseNumber;
  double? _competitorCommissionPercent;
  bool _isUploadingImage = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _name = widget.restaurant.name;
    _description = widget.restaurant.description;
    _address = widget.restaurant.address;
    _foodLicenseNumber = widget.restaurant.foodLicenseNumber;
    _imageUrlController.text = widget.restaurant.imageUrl;
    _competitorCommissionPercent = widget.restaurant.competitorCommissionPercent;
  }

  @override
  void dispose() {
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
      setState(() => _isSaving = true);

      try {
        await widget.onSave({
          'name': _name,
          'description': _description,
          'address': _address,
          'foodLicenseNumber': _foodLicenseNumber,
          'imageUrl': _imageUrlController.text.trim(),
          'competitorCommissionPercent': _competitorCommissionPercent,
        });
        if (mounted) {
          Navigator.of(context).pop();
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isSaving = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to save changes: $e'),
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
          width: 480,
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
                          Icon(Icons.edit, color: AppTheme.primaryAccent, size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Edit Restaurant Details',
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
                        onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  const Divider(color: AppTheme.borderLight, height: 20),

                  TextFormField(
                    initialValue: _name,
                    decoration: InputDecoration(
                      labelText: 'Restaurant Name*',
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

                  TextFormField(
                    initialValue: _description,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Description',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                    onSaved: (v) => _description = v?.trim() ?? '',
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    initialValue: _address,
                    decoration: InputDecoration(
                      labelText: 'Address*',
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

                  TextFormField(
                    initialValue: _foodLicenseNumber,
                    decoration: InputDecoration(
                      labelText: 'FSSAI License Number',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                    onSaved: (v) => _foodLicenseNumber = v?.trim() ?? '',
                  ),
                  const SizedBox(height: 12),

                  AdminImageInputSection(
                    controller: _imageUrlController,
                    label: 'Restaurant Image',
                    urlHint: 'https://images.unsplash.com/photo...',
                    onUploadingChanged: (uploading) => setState(() => _isUploadingImage = uploading),
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    initialValue: _competitorCommissionPercent != null ? _competitorCommissionPercent.toString() : '',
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
                        onPressed: (_isSaving || _isUploadingImage) ? null : () => Navigator.of(context).pop(),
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
                        onPressed: (_isSaving || _isUploadingImage) ? null : _submit,
                        child: _isSaving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Text('Save Changes', style: TextStyle(fontWeight: FontWeight.bold)),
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
