import 'dart:ui';

import 'package:flutter/material.dart';

import '../models/city.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class AddDeliveryPartnerDialog extends StatefulWidget {
  final List<City> cities;
  final String? initialCityId;
  final VoidCallback onPartnerCreated;

  const AddDeliveryPartnerDialog({
    super.key,
    required this.cities,
    this.initialCityId,
    required this.onPartnerCreated,
  });

  @override
  State<AddDeliveryPartnerDialog> createState() =>
      _AddDeliveryPartnerDialogState();
}

class _AddDeliveryPartnerDialogState extends State<AddDeliveryPartnerDialog> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();
  AutovalidateMode _autoValidateMode = AutovalidateMode.disabled;

  String _name = '';
  String _phone = '';
  String _upiId = '';
  String? _selectedCityId;
  String _vehicleNumber = '';
  String _drivingLicenseNumber = '';
  int _age = 24;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    if (widget.cities.isNotEmpty) {
      if (widget.initialCityId != null &&
          widget.cities.any((c) => c.id == widget.initialCityId)) {
        _selectedCityId = widget.initialCityId;
      } else {
        _selectedCityId = widget.cities.first.id;
      }
    }
  }

  Future<void> _submit() async {
    setState(() {
      _autoValidateMode = AutovalidateMode.onUserInteraction;
    });

    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      if (_selectedCityId == null || _selectedCityId!.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select an operating city.')),
        );
        return;
      }

      setState(() => _isSubmitting = true);

      try {
        await _apiService.createDeliveryPartner(
          name: _name,
          phone: _phone,
          cityId: _selectedCityId!,
          vehicleNumber: _vehicleNumber,
          drivingLicenseNumber: _drivingLicenseNumber,
          age: _age,
          upiId: _upiId,
        );

        if (mounted) {
          Navigator.of(context).pop();
          widget.onPartnerCreated();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Delivery Partner "$_name" registered successfully!',
              ),
              backgroundColor: AppTheme.successText,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isSubmitting = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error registering rider: $e'),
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
                      const Expanded(
                        child: Row(
                          children: [
                            Icon(
                              Icons.two_wheeler,
                              color: AppTheme.primaryAccent,
                              size: 22,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Onboard Delivery Partner',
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
                        icon: const Icon(
                          Icons.close,
                          color: AppTheme.textSecondary,
                          size: 20,
                        ),
                        onPressed: _isSubmitting
                            ? null
                            : () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  const Divider(color: AppTheme.borderLight, height: 20),

                  // Full Name
                  TextFormField(
                    decoration: InputDecoration(
                      labelText: 'Full Name*',
                      hintText: 'e.g. Amit Kumar',
                      prefixIcon: const Icon(
                        Icons.person_outline,
                        size: 18,
                        color: AppTheme.textSecondary,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                    buildCounter: (
                      context, {
                      required currentLength,
                      required isFocused,
                      maxLength,
                    }) => null,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Full name is required';
                      }
                      if (v.trim().length < 2) {
                        return 'Must be at least 2 characters';
                      }
                      return null;
                    },
                    onSaved: (v) => _name = v!.trim(),
                  ),
                  const SizedBox(height: 12),

                  // Mobile Phone Number
                  TextFormField(
                    decoration: InputDecoration(
                      labelText: 'Mobile Phone Number*',
                      hintText: '9811223344',
                      prefixIcon: const Icon(
                        Icons.phone_outlined,
                        size: 18,
                        color: AppTheme.textSecondary,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                    keyboardType: TextInputType.phone,
                    buildCounter: (
                      context, {
                      required currentLength,
                      required isFocused,
                      maxLength,
                    }) => null,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Phone number is required';
                      }
                      if (v.trim().length < 10) {
                        return 'Must be at least 10 digits';
                      }
                      return null;
                    },
                    onSaved: (v) => _phone = v!.trim(),
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    decoration: InputDecoration(
                      labelText: 'UPI ID*',
                      hintText: 'rider@upi',
                      prefixIcon: const Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 18,
                        color: AppTheme.textSecondary,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) {
                      final value = v?.trim() ?? '';
                      if (value.isEmpty) return 'UPI ID is required';
                      if (!RegExp(
                        r'^[A-Za-z0-9._-]{2,100}@[A-Za-z0-9.-]{2,50}$',
                      ).hasMatch(value)) {
                        return 'Enter a valid UPI ID';
                      }
                      return null;
                    },
                    onSaved: (v) => _upiId = v!.trim(),
                  ),
                  const SizedBox(height: 12),

                  // Operating City Dropdown
                  DropdownButtonFormField<String>(
                    initialValue: _selectedCityId,
                    decoration: InputDecoration(
                      labelText: 'Assigned Operating City*',
                      prefixIcon: const Icon(
                        Icons.location_city,
                        size: 18,
                        color: AppTheme.textSecondary,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                    items: widget.cities.map((city) {
                      return DropdownMenuItem<String>(
                        value: city.id,
                        child: Text(
                          city.name,
                          style: const TextStyle(fontSize: 13),
                        ),
                      );
                    }).toList(),
                    validator: (v) => v == null || v.isEmpty
                        ? 'Operating city is required'
                        : null,
                    onChanged: (v) => setState(() => _selectedCityId = v),
                  ),
                  const SizedBox(height: 12),

                  // Vehicle Number & Driving License Row
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          decoration: InputDecoration(
                            labelText: 'Vehicle Number*',
                            hintText: 'MP09AB1234',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                          ),
                          buildCounter: (
                            context, {
                            required currentLength,
                            required isFocused,
                            maxLength,
                          }) => null,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Vehicle number required';
                            }
                            return null;
                          },
                          onSaved: (v) =>
                              _vehicleNumber = v!.trim().toUpperCase(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          decoration: InputDecoration(
                            labelText: 'DL Number*',
                            hintText: 'DL092021001234',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                          ),
                          buildCounter: (
                            context, {
                            required currentLength,
                            required isFocused,
                            maxLength,
                          }) => null,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'DL number required';
                            }
                            return null;
                          },
                          onSaved: (v) =>
                              _drivingLicenseNumber = v!.trim().toUpperCase(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Age
                  TextFormField(
                    initialValue: '24',
                    decoration: InputDecoration(
                      labelText: 'Age (Min 18)*',
                      hintText: '24',
                      prefixIcon: const Icon(
                        Icons.cake_outlined,
                        size: 18,
                        color: AppTheme.textSecondary,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                    keyboardType: TextInputType.number,
                    buildCounter: (
                      context, {
                      required currentLength,
                      required isFocused,
                      maxLength,
                    }) => null,
                    validator: (v) {
                      final val = int.tryParse(v ?? '');
                      if (val == null || val < 18) return 'Age must be 18+';
                      return null;
                    },
                    onSaved: (v) => _age = int.tryParse(v ?? '') ?? 24,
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
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: _isSubmitting
                            ? null
                            : () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryAccent,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: _isSubmitting ? null : _submit,
                          icon: _isSubmitting
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.two_wheeler, size: 16),
                          label: const Text(
                            'Submit & Register',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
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
