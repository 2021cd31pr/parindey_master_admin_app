import 'dart:async';
import 'package:flutter/material.dart';
import '../models/admin_order.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_container.dart';
import '../widgets/order_dispatch_dialog.dart';

class AdminOrderDispatchScreen extends StatefulWidget {
  const AdminOrderDispatchScreen({super.key});

  @override
  State<AdminOrderDispatchScreen> createState() => _AdminOrderDispatchScreenState();
}

class _AdminOrderDispatchScreenState extends State<AdminOrderDispatchScreen>
    with SingleTickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  late TabController _tabController;

  List<AdminOrder> _orders = [];
  bool _isLoading = true;
  Timer? _pollingTimer;
  Timer? _tickerTimer;
  StreamSubscription<String>? _sseSubscription;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _loadOrders();
    _startLiveSyncAndTimer();
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _tickerTimer?.cancel();
    _sseSubscription?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  void _startLiveSyncAndTimer() {
    _tickerTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });

    _pollingTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      _loadOrders(quiet: true);
    });

    _sseSubscription = _apiService.connectAdminSseStream().listen((eventData) {
      if (mounted) {
        _loadOrders(quiet: true);
        if (eventData.contains('PLACED') || eventData.contains('ORDER')) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.notifications_active, color: Colors.white, size: 18),
                  SizedBox(width: 8),
                  Text('🔔 NEW ORDER PLACED! Added to live list.'),
                ],
              ),
              backgroundColor: AppTheme.primaryAccent,
              duration: Duration(seconds: 4),
            ),
          );
        }
      }
    });
  }

  Future<void> _loadOrders({bool quiet = false}) async {
    if (!quiet && _orders.isEmpty) {
      setState(() => _isLoading = true);
    }

    try {
      final fetchedOrders = await _apiService.fetchAdminOrders();
      if (mounted) {
        setState(() {
          _orders = fetchedOrders;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted && !quiet) {
        setState(() => _isLoading = false);
      }
    }
  }

  bool _hasNoRider(AdminOrder order) {
    return order.deliveryPartnerId == null &&
        (order.deliveryPartnerPhone == null || order.deliveryPartnerPhone!.trim().isEmpty);
  }

  bool _isClosed(AdminOrder order) {
    return order.status == 'DELIVERED' || order.status == 'CANCELLED';
  }

  List<AdminOrder> _filterOrdersByStatus(String tabKey) {
    if (tabKey == 'NEW') {
      return _orders.where((o) => _hasNoRider(o) && !_isClosed(o)).toList();
    }
    if (tabKey == 'NEEDS_RIDER') {
      return _orders.where((o) => _hasNoRider(o) && !_isClosed(o)).toList();
    }
    if (tabKey == 'ACTIVE') {
      return _orders.where((o) => !_hasNoRider(o) && !_isClosed(o)).toList();
    }
    if (tabKey == 'DELIVERED') {
      return _orders.where((o) => o.status == 'DELIVERED').toList();
    }
    return _orders; // ALL
  }

  void _openDispatchDialog(AdminOrder order) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => OrderDispatchDialog(
        order: order,
        onAssigned: () => _loadOrders(quiet: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('LIVE ORDERS & DISPATCH'),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0.5,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppTheme.successBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.wifi_tethering, size: 12, color: AppTheme.successText),
                SizedBox(width: 4),
                Text('SSE LIVE', style: TextStyle(color: AppTheme.successText, fontSize: 10, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.textPrimary),
            onPressed: () => _loadOrders(quiet: false),
            tooltip: 'Refresh Orders',
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              indicatorColor: AppTheme.primaryAccent,
              labelColor: AppTheme.primaryAccent,
              unselectedLabelColor: AppTheme.textSecondary,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
              isScrollable: true,
              tabs: const [
                Tab(text: '⚡ New Orders'),
                Tab(text: '🛵 Needs Rider'),
                Tab(text: '🚚 Active / With Rider'),
                Tab(text: '✅ Delivered'),
                Tab(text: 'All Orders'),
              ],
            ),
          ),
        ),
      ),
      body: _isLoading && _orders.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppTheme.primaryAccent),
                  SizedBox(height: 16),
                  Text('Connecting to Live Order Stream...', style: TextStyle(color: AppTheme.textSecondary)),
                ],
              ),
            )
          : TabBarView(
              controller: _tabController,
              children: [
                _buildOrdersList('NEW', 'No new unassigned orders.'),
                _buildOrdersList('NEEDS_RIDER', 'No active orders awaiting rider assignment.'),
                _buildOrdersList('ACTIVE', 'No active deliveries with riders currently in transit.'),
                _buildOrdersList('DELIVERED', 'No completed orders recorded yet.'),
                _buildOrdersList('ALL', 'No orders found in database.'),
              ],
            ),
    );
  }

  Widget _buildOrdersList(String statusFilter, String emptyMsg) {
    final filtered = _filterOrdersByStatus(statusFilter);

    if (filtered.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.delivery_dining, size: 48, color: AppTheme.textSecondary),
              const SizedBox(height: 12),
              Text(
                emptyMsg,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryAccent,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => _loadOrders(quiet: false),
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Refresh Orders'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: AppTheme.primaryAccent,
      onRefresh: () => _loadOrders(quiet: false),
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: filtered.length,
        itemBuilder: (ctx, idx) {
          final order = filtered[idx];
          final formattedOrderNum = order.orderNumber.length > 8
              ? order.orderNumber.substring(0, 8).toUpperCase()
              : order.orderNumber;

          final showAssignRider = !_isClosed(order);

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            child: GlassContainer(
              borderRadius: 14,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Row: Order ID, Status Badge & Kitchen Timer
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Order #$formattedOrderNum',
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _buildStatusBadge(order.status),
                    ],
                  ),
                  const Divider(color: AppTheme.borderLight, height: 16),

                  // Kitchen Prep Live Countdown Timer
                  if (order.prepEndsAt != null && order.prepEndsAt!.isNotEmpty) ...[
                    _buildKitchenCountdownBar(order),
                    const SizedBox(height: 10),
                  ],

                  // Pickup & Drop Locations
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Column(
                        children: [
                          Icon(Icons.store, size: 16, color: AppTheme.primaryAccent),
                          SizedBox(height: 14),
                          Icon(Icons.location_on, size: 16, color: Color(0xFF059669)),
                        ],
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pickup: ${order.restaurantName}',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.textPrimary),
                            ),
                            if (order.restaurantAddress.isNotEmpty)
                              Text(
                                order.restaurantAddress,
                                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            const SizedBox(height: 8),
                            Text(
                              'Drop: ${order.customerName} (${order.customerPhone})',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.textPrimary),
                            ),
                            if (order.deliveryAddress.isNotEmpty)
                              Text(
                                order.deliveryAddress,
                                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '₹${order.totalAmount.toStringAsFixed(0)}',
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${order.itemsCount} Items',
                            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10),
                          ),
                        ],
                      ),
                    ],
                  ),

                  // Financial Settlement Breakdown
                  const SizedBox(height: 8),
                  Theme(
                    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: EdgeInsets.zero,
                      title: const Text(
                        '💰 Financial Breakdown & Settlement',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.primaryAccent),
                      ),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppTheme.borderLight),
                          ),
                          child: Column(
                            children: [
                              _buildFinancialRow('Food Subtotal:', '₹${order.foodSubtotal.toStringAsFixed(2)}'),
                              _buildFinancialRow('Packaging Charge:', '₹${order.packagingCharge.toStringAsFixed(2)}'),
                              _buildFinancialRow('Delivery Fee (${order.distanceKm} km):', '₹${order.deliveryFee.toStringAsFixed(2)}'),
                              if (order.longDistanceFee > 0)
                                _buildFinancialRow('Long Distance Fee:', '₹${order.longDistanceFee.toStringAsFixed(2)}'),
                              _buildFinancialRow('Platform Fee:', '₹${order.platformFee.toStringAsFixed(2)}'),
                              _buildFinancialRow('Govt GST Tax:', '₹${order.gstAmount.toStringAsFixed(2)}'),
                              if (order.couponDiscount > 0)
                                _buildFinancialRow('Coupon Discount (${order.appliedCouponCode}):', '-₹${order.couponDiscount.toStringAsFixed(2)}', isDiscount: true),
                              const Divider(color: AppTheme.borderLight, height: 12),
                              _buildFinancialRow('Total Customer Paid:', '₹${order.totalAmount.toStringAsFixed(2)}', isTotal: true),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Hotel Comm: ${order.hotelCommissionPercent}%', style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary, fontWeight: FontWeight.bold)),
                                  Text('Swiggy Rate: ${order.competitorCommissionPercent}%', style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary, fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Delivery Partner Assigned Badge
                  if (order.deliveryPartnerName != null && order.deliveryPartnerName!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.two_wheeler, size: 14, color: AppTheme.textPrimary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Assigned Rider: ${order.deliveryPartnerName} (${order.deliveryPartnerPhone ?? "N/A"})',
                              style: const TextStyle(color: AppTheme.textPrimary, fontSize: 11, fontWeight: FontWeight.bold),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Action Button ("Assign Delivery Boy")
                  if (showAssignRider) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryAccent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: () => _openDispatchDialog(order),
                        icon: const Icon(Icons.delivery_dining, size: 16),
                        label: Text(
                          _hasNoRider(order) ? 'Assign Delivery Partner' : 'Re-Assign Delivery Partner',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFinancialRow(String label, String value, {bool isTotal = false, bool isDiscount = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: isDiscount ? AppTheme.successText : (isTotal ? AppTheme.textPrimary : AppTheme.textSecondary),
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 11,
              color: isDiscount ? AppTheme.successText : (isTotal ? AppTheme.primaryAccent : AppTheme.textPrimary),
              fontWeight: isTotal ? FontWeight.bold : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bgColor;
    Color textColor;
    String labelText;

    switch (status) {
      case 'PLACED':
        bgColor = const Color(0xFFFFFBEB);
        textColor = const Color(0xFFD97706);
        labelText = 'PLACED - NEW ORDER';
        break;
      case 'ACCEPTED':
        bgColor = const Color(0xFFEEF2FF);
        textColor = const Color(0xFF4F46E5);
        labelText = 'ACCEPTED - COOKING';
        break;
      case 'RIDER_ASSIGNED':
        bgColor = const Color(0xFFF5F3FF);
        textColor = const Color(0xFF7C3AED);
        labelText = 'RIDER ASSIGNED';
        break;
      case 'OUT_FOR_PICKUP':
        bgColor = const Color(0xFFECFDF5);
        textColor = const Color(0xFF059669);
        labelText = 'RIDER EN ROUTE TO SHOP';
        break;
      case 'REACHED_RESTAURANT':
        bgColor = const Color(0xFFECFDF5);
        textColor = const Color(0xFF059669);
        labelText = 'RIDER AT SHOP';
        break;
      case 'PREPARING':
        bgColor = const Color(0xFFFFFBEB);
        textColor = const Color(0xFFD97706);
        labelText = 'PREPARING IN KITCHEN';
        break;
      case 'READY_FOR_PICKUP':
        bgColor = const Color(0xFFECFDF5);
        textColor = const Color(0xFF059669);
        labelText = 'FOOD READY ON COUNTER';
        break;
      case 'OUT_FOR_DELIVERY':
        bgColor = const Color(0xFFEEF2FF);
        textColor = const Color(0xFF4F46E5);
        labelText = 'OUT FOR DELIVERY';
        break;
      case 'ARRIVED_AT_CUSTOMER':
        bgColor = const Color(0xFFECFDF5);
        textColor = const Color(0xFF059669);
        labelText = 'ARRIVED AT CUSTOMER';
        break;
      case 'DELIVERED':
        bgColor = AppTheme.successBg;
        textColor = AppTheme.successText;
        labelText = 'DELIVERED';
        break;
      case 'CANCELLED':
        bgColor = AppTheme.errorBg;
        textColor = AppTheme.errorText;
        labelText = 'CANCELLED';
        break;
      default:
        bgColor = const Color(0xFFF1F5F9);
        textColor = AppTheme.textPrimary;
        labelText = status;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        labelText,
        style: TextStyle(
          color: textColor,
          fontSize: 9,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildKitchenCountdownBar(AdminOrder order) {
    try {
      final endTime = DateTime.parse(order.prepEndsAt!);
      final remainingSecs = endTime.difference(DateTime.now()).inSeconds;

      if (remainingSecs <= 0) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppTheme.warningBg,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.timer_off, size: 12, color: AppTheme.warningText),
              const SizedBox(width: 4),
              Text(
                '⏱️ Prep Time Completed / Ready Soon ${order.prepExtendedCount > 0 ? " (+${order.prepExtendedCount * 5}m)" : ""}',
                style: const TextStyle(color: AppTheme.warningText, fontSize: 10, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        );
      }

      final minutes = (remainingSecs / 60).floor();
      final seconds = remainingSecs % 60;
      final formattedTime = '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFECFDF5),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFF059669).withValues(alpha: 0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.timer, size: 12, color: Color(0xFF059669)),
            const SizedBox(width: 4),
            Text(
              '⏱️ $formattedTime remaining in kitchen ${order.prepExtendedCount > 0 ? " (+${order.prepExtendedCount * 5}m)" : ""}',
              style: const TextStyle(color: Color(0xFF059669), fontSize: 10, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      );
    } catch (_) {
      return const SizedBox.shrink();
    }
  }
}
