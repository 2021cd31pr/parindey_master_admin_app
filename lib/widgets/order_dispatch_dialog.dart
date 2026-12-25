import 'dart:ui';
import 'package:flutter/material.dart';
import '../models/admin_order.dart';
import '../models/delivery_partner.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class OrderDispatchDialog extends StatefulWidget {
  final AdminOrder order;
  final VoidCallback onAssigned;

  const OrderDispatchDialog({
    super.key,
    required this.order,
    required this.onAssigned,
  });

  @override
  State<OrderDispatchDialog> createState() => _OrderDispatchDialogState();
}

class _OrderDispatchDialogState extends State<OrderDispatchDialog> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  AutovalidateMode _autoValidateMode = AutovalidateMode.disabled;

  List<DeliveryPartner> _availableRiders = [];
  DeliveryPartner? _selectedRider;
  bool _isLoadingRiders = true;
  bool _riderLoadFailed = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchAvailableRiders();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  bool _isRiderIneligible(DeliveryPartner rider) {
    if (rider.isWalletBlocked) return true;
    if (widget.order.isCod &&
        rider.hasFloatingWalletData &&
        rider.remainingCodLimitInr < widget.order.totalAmount) {
      return true;
    }
    return false;
  }

  Future<void> _fetchAvailableRiders() async {
    setState(() {
      _isLoadingRiders = true;
      _riderLoadFailed = false;
    });
    try {
      final riders = await _apiService.fetchDeliveryPartners();
      riders.sort((a, b) {
        final aIneligible = _isRiderIneligible(a) ? 1 : 0;
        final bIneligible = _isRiderIneligible(b) ? 1 : 0;
        if (aIneligible != bIneligible) return aIneligible.compareTo(bIneligible);
        final aAvail = a.available ? 0 : 1;
        final bAvail = b.available ? 0 : 1;
        if (aAvail != bAvail) return aAvail.compareTo(bAvail);
        return DeliveryPartner.compareFreeFirst(a, b);
      });
      final eligibleRiders = riders.where((r) => !_isRiderIneligible(r)).toList();
      final preferredRider =
          eligibleRiders.where((r) => r.available).firstOrNull ??
          eligibleRiders.firstOrNull;
      if (mounted) {
        setState(() {
          _availableRiders = riders;
          _isLoadingRiders = false;
          if (preferredRider != null) {
            _selectedRider = preferredRider;
            _nameController.text = preferredRider.name;
            _phoneController.text = preferredRider.phone;
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingRiders = false;
          _riderLoadFailed = true;
        });
      }
    }
  }

  Future<void> _submit() async {
    setState(() {
      _autoValidateMode = AutovalidateMode.onUserInteraction;
      _errorMessage = null;
    });

    if (_selectedRider != null && _isRiderIneligible(_selectedRider!)) {
      setState(() {
        _errorMessage = _selectedRider!.isWalletBlocked
            ? 'Selected rider is ineligible (Wallet Full - Clear Cash First). Please choose another rider.'
            : 'Selected rider remaining COD limit (₹${_selectedRider!.remainingCodLimitInr.toStringAsFixed(0)}) is less than order total (₹${widget.order.totalAmount.toStringAsFixed(0)}).';
      });
      return;
    }

    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      setState(() => _isSubmitting = true);

      final partnerName = _nameController.text.trim();
      final partnerPhone = _phoneController.text.trim();

      try {
        await _apiService.assignDeliveryPartner(
          orderId: widget.order.id,
          deliveryPartnerId: _selectedRider?.id,
          deliveryPartnerName: partnerName,
          deliveryPartnerPhone: partnerPhone,
        );
        if (mounted) {
          Navigator.of(context).pop();
          widget.onAssigned();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Order #${widget.order.orderNumber} assigned to $partnerName! Status updated to RIDER_ASSIGNED.'),
              backgroundColor: AppTheme.successText,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          final msg = e is ApiException
              ? e.message
              : e.toString().replaceFirst('Exception: ', '');
          setState(() {
            _isSubmitting = false;
            _errorMessage = msg;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(msg),
              backgroundColor: AppTheme.errorText,
              duration: const Duration(seconds: 5),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final formattedOrderNumber = widget.order.orderNumber.length > 8
        ? widget.order.orderNumber.substring(0, 8).toUpperCase()
        : widget.order.orderNumber;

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
                      const Expanded(
                        child: Row(
                          children: [
                            Icon(Icons.delivery_dining, color: AppTheme.primaryAccent, size: 22),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Assign Delivery Partner',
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
                        onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  const Divider(color: AppTheme.borderLight, height: 20),

                  // Order Summary Chip (Fixed RenderFlex Overflow)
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
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Order #$formattedOrderNumber${widget.order.isCod ? ' (COD)' : ''}',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '₹${widget.order.totalAmount.toStringAsFixed(0)}',
                              style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryAccent, fontSize: 13),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Pickup: ${widget.order.restaurantName}',
                          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'Drop: ${widget.order.customerName} (${widget.order.deliveryAddress})',
                          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Available Rider Selection Dropdown (if available)
                  if (_isLoadingRiders)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: LinearProgressIndicator(color: AppTheme.primaryAccent),
                    )
                  else if (_riderLoadFailed)
                    TextButton(
                      onPressed: _fetchAvailableRiders,
                      child: const Text('Could not load riders. Retry'),
                    )
                  else if (_availableRiders.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 14),
                      child: Text('No online riders are available for dispatch.'),
                    )
                  else ...[
                    DropdownButtonFormField<DeliveryPartner>(
                      initialValue: _selectedRider,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'Select online rider',
                        prefixIcon: const Icon(Icons.two_wheeler, size: 18, color: AppTheme.successText),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      ),
                      items: _availableRiders.map((rider) {
                        final isWalletBlocked = rider.isWalletBlocked;
                        final isCodCapacityLow = !isWalletBlocked &&
                            widget.order.isCod &&
                            rider.hasFloatingWalletData &&
                            rider.remainingCodLimitInr < widget.order.totalAmount;
                        final isIneligible = isWalletBlocked || isCodCapacityLow;
                        final isFree = !isIneligible && rider.available && rider.activeOrderCount == 0;
                        final badgeText = isWalletBlocked
                            ? 'Wallet Full - Clear Cash First'
                            : isCodCapacityLow
                            ? 'Rem COD: ₹${rider.remainingCodLimitInr.toStringAsFixed(0)} (Too Low)'
                            : !rider.available
                            ? 'OFFLINE'
                            : widget.order.isCod && rider.hasFloatingWalletData
                            ? '${isFree ? 'FREE' : '${rider.activeOrderCount} active'} · Rem ₹${rider.remainingCodLimitInr.toStringAsFixed(0)}'
                            : isFree
                            ? 'FREE (0)'
                            : '${rider.activeOrderCount} active';
                        final badgeBg = isIneligible
                            ? AppTheme.errorBg
                            : !rider.available
                            ? AppTheme.surfaceElevated
                            : isFree
                            ? AppTheme.successBg
                            : AppTheme.warningBg;
                        final badgeFg = isIneligible
                            ? AppTheme.errorText
                            : !rider.available
                            ? AppTheme.textSecondary
                            : isFree
                            ? AppTheme.successText
                            : AppTheme.warningText;
                        return DropdownMenuItem<DeliveryPartner>(
                          value: rider,
                          enabled: !isIneligible,
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${rider.name} (${rider.phone})',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.bold,
                                    color: isIneligible ? AppTheme.textSecondary : AppTheme.textPrimary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: badgeBg,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  badgeText,
                                  style: TextStyle(
                                    color: badgeFg,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (rider) {
                        if (rider != null && !_isRiderIneligible(rider)) {
                          setState(() {
                            _selectedRider = rider;
                            _nameController.text = rider.name;
                            _phoneController.text = rider.phone;
                            _errorMessage = null;
                          });
                        }
                      },
                    ),
                    if (_selectedRider != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            _selectedRider!.isFree ? Icons.check_circle : Icons.delivery_dining,
                            size: 14,
                            color: _selectedRider!.isFree ? AppTheme.successText : AppTheme.warningText,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _selectedRider!.isFree
                                  ? 'Rider is FREE (0 active orders) - prioritized first'
                                  : 'Rider currently has ${_selectedRider!.activeOrderCount} active order(s)',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: _selectedRider!.isFree ? AppTheme.successText : AppTheme.warningText,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      if (widget.order.isCod) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Remaining COD limit: ₹${_selectedRider!.remainingCodLimitInr.toStringAsFixed(0)} / ₹1,000',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: _selectedRider!.remainingCodLimitInr < widget.order.totalAmount
                                ? AppTheme.errorText
                                : AppTheme.secondaryAccent,
                          ),
                        ),
                      ],
                    ],
                    const SizedBox(height: 14),
                  ],

                  // Delivery Partner Name Field
                  TextFormField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: 'Delivery Boy Full Name*',
                      hintText: 'e.g. Amit Kumar',
                      prefixIcon: const Icon(Icons.person_outline, size: 18, color: AppTheme.textSecondary),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Delivery boy name is required';
                      if (v.trim().length < 2) return 'Name must be at least 2 characters';
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  // Delivery Partner Phone Field
                  TextFormField(
                    controller: _phoneController,
                    decoration: InputDecoration(
                      labelText: 'Delivery Boy Mobile Number*',
                      hintText: 'e.g. 9811223344',
                      prefixIcon: const Icon(Icons.phone_outlined, size: 18, color: AppTheme.textSecondary),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    keyboardType: TextInputType.phone,
                    buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Mobile number is required';
                      if (v.trim().length < 10) return 'Must be at least 10 digits';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  if (_errorMessage != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: AppTheme.errorBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppTheme.errorText.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.error_outline, color: AppTheme.errorText, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(
                                color: AppTheme.errorText,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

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
                        onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryAccent,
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
                              : const Icon(Icons.send_rounded, size: 16),
                          label: const Text('Confirm & Dispatch', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12), overflow: TextOverflow.ellipsis),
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
