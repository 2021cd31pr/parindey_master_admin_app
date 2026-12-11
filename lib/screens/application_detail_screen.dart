import 'package:flutter/material.dart';
import '../models/restaurant_application.dart';
import '../theme/app_theme.dart';
import '../widgets/approve_application_dialog.dart';
import '../widgets/glass_container.dart';
import '../widgets/reject_application_dialog.dart';

class ApplicationDetailScreen extends StatefulWidget {
  final RestaurantApplication application;
  final VoidCallback onUpdated;

  const ApplicationDetailScreen({
    super.key,
    required this.application,
    required this.onUpdated,
  });

  @override
  State<ApplicationDetailScreen> createState() => _ApplicationDetailScreenState();
}

class _ApplicationDetailScreenState extends State<ApplicationDetailScreen> {
  late RestaurantApplication _app;

  @override
  void initState() {
    super.initState();
    _app = widget.application;
  }

  void _openApproveDialog() async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => ApproveApplicationDialog(
        application: _app,
        onApproved: () {},
      ),
    );

    if (result == true && mounted) {
      setState(() {
        _app = RestaurantApplication(
          id: _app.id,
          restaurantName: _app.restaurantName,
          description: _app.description,
          address: _app.address,
          cityName: _app.cityName,
          latitude: _app.latitude,
          longitude: _app.longitude,
          foodLicenseNumber: _app.foodLicenseNumber,
          imageUrl: _app.imageUrl,
          ownerFullName: _app.ownerFullName,
          ownerPhone: _app.ownerPhone,
          ownerEmail: _app.ownerEmail,
          status: 'APPROVED',
          assignedUsername: _app.assignedUsername,
          createdAt: _app.createdAt,
        );
      });
      widget.onUpdated();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Shop ${_app.restaurantName} APPROVED & ACTIVATED!'),
          backgroundColor: AppTheme.successText,
        ),
      );
    }
  }

  void _openRejectDialog() async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => RejectApplicationDialog(
        application: _app,
        onRejected: () {},
      ),
    );

    if (result == true && mounted) {
      setState(() {
        _app = RestaurantApplication(
          id: _app.id,
          restaurantName: _app.restaurantName,
          description: _app.description,
          address: _app.address,
          cityName: _app.cityName,
          latitude: _app.latitude,
          longitude: _app.longitude,
          foodLicenseNumber: _app.foodLicenseNumber,
          imageUrl: _app.imageUrl,
          ownerFullName: _app.ownerFullName,
          ownerPhone: _app.ownerPhone,
          ownerEmail: _app.ownerEmail,
          status: 'REJECTED',
          createdAt: _app.createdAt,
        );
      });
      widget.onUpdated();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Shop ${_app.restaurantName} REJECTED.'),
          backgroundColor: AppTheme.errorText,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPending = _app.status == 'PENDING';
    final isApproved = _app.status == 'APPROVED';

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(_app.restaurantName.toUpperCase()),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0.5,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isPending
                  ? AppTheme.warningBg
                  : (isApproved ? AppTheme.successBg : AppTheme.errorBg),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              _app.status,
              style: TextStyle(
                color: isPending
                    ? AppTheme.warningText
                    : (isApproved ? AppTheme.successText : AppTheme.errorText),
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. STOREFRONT PHOTO PREVIEW
            GlassContainer(
              borderRadius: 14,
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Storefront Photo',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textPrimary),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      height: 180,
                      width: double.infinity,
                      child: _app.imageUrl.isNotEmpty
                          ? Image.network(
                              _app.imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (c, e, s) => Container(
                                color: const Color(0xFFF1F5F9),
                                child: const Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.storefront, size: 36, color: AppTheme.textSecondary),
                                      SizedBox(height: 6),
                                      Text('Store Image Preview', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          : Container(
                              color: const Color(0xFFF1F5F9),
                              child: const Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.storefront, size: 36, color: AppTheme.textSecondary),
                                    SizedBox(height: 6),
                                    Text('No image provided', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                                  ],
                                ),
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // 2. SHOP INFO CARD
            GlassContainer(
              borderRadius: 14,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.business, color: AppTheme.primaryAccent, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'Shop Application Details',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textPrimary),
                      ),
                    ],
                  ),
                  const Divider(color: AppTheme.borderLight, height: 20),

                  _buildInfoRow('Restaurant Name:', _app.restaurantName),
                  _buildInfoRow('City:', _app.cityName.isNotEmpty ? _app.cityName : 'N/A'),
                  _buildInfoRow('Address:', _app.address.isNotEmpty ? _app.address : 'N/A'),
                  _buildInfoRow('GPS Location:', '${_app.latitude.toStringAsFixed(4)}, ${_app.longitude.toStringAsFixed(4)}'),
                  _buildInfoRow('FSSAI License:', _app.foodLicenseNumber.isNotEmpty ? _app.foodLicenseNumber : 'Pending Verification'),
                  if (_app.description.isNotEmpty) _buildInfoRow('Description:', _app.description),
                  if (_app.createdAt.isNotEmpty) _buildInfoRow('Submitted Date:', _app.createdAt),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // 3. OWNER CONTACT INFO CARD
            GlassContainer(
              borderRadius: 14,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.person, color: AppTheme.primaryAccent, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'Applicant Owner Information',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textPrimary),
                      ),
                    ],
                  ),
                  const Divider(color: AppTheme.borderLight, height: 20),

                  _buildInfoRow('Owner Full Name:', _app.ownerFullName),
                  _buildInfoRow('Mobile Phone:', _app.ownerPhone.isNotEmpty ? _app.ownerPhone : 'N/A'),
                  if (_app.ownerEmail.isNotEmpty) _buildInfoRow('Email Address:', _app.ownerEmail),
                  if (_app.assignedUsername != null && _app.assignedUsername!.isNotEmpty)
                    _buildInfoRow('Assigned Login:', _app.assignedUsername!),
                  if (_app.rejectionReason != null && _app.rejectionReason!.isNotEmpty)
                    _buildInfoRow('Rejection Reason:', _app.rejectionReason!, isErrorText: true),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 4. ACTION BUTTONS (Approve & Assign Login / Reject)
            if (isPending) ...[
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.errorText,
                        side: const BorderSide(color: AppTheme.errorText),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: _openRejectDialog,
                      icon: const Icon(Icons.block, size: 18),
                      label: const Text('Reject Application', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.successText,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: _openApproveDialog,
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: const Text('Approve & Assign Login', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {bool isErrorText = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: isErrorText ? AppTheme.errorText : AppTheme.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
