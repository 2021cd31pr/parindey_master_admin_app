import 'dart:async';
import 'package:flutter/material.dart';
import '../models/admin_order.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_kpi_graphs.dart';
import '../widgets/dark_loading_widgets.dart';
import '../widgets/glass_container.dart';
import '../widgets/order_dispatch_dialog.dart';
import '../widgets/web_responsive_layout.dart';

class AdminOrderDispatchScreen extends StatefulWidget {
  final bool embedded;

  const AdminOrderDispatchScreen({super.key, this.embedded = false});

  @override
  State<AdminOrderDispatchScreen> createState() => _AdminOrderDispatchScreenState();
}

class _AdminOrderDispatchScreenState extends State<AdminOrderDispatchScreen> {
  final ApiService _apiService = ApiService();

  List<AdminOrder> _orders = [];
  bool _isLoading = true;
  bool _isRefreshing = false;
  int _animSeed = 0;
  String _selectedTab = 'NEEDS_RIDER';
  String _searchQuery = '';
  StreamSubscription<String>? _sseSubscription;
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    _loadOrders(quiet: false);

    _pollingTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) _loadOrders(quiet: true);
    });

    _sseSubscription = _apiService.connectAdminSseStream().listen((eventData) {
      if (mounted) {
        _loadOrders(quiet: true);
        if (eventData.contains('PLACED') || eventData.contains('ORDER')) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.notifications_active, color: AppTheme.secondaryAccent, size: 18),
                  SizedBox(width: 8),
                  Text('New order update received!'),
                ],
              ),
              duration: Duration(seconds: 3),
            ),
          );
        }
      }
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _sseSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadOrders({bool quiet = false}) async {
    if (!quiet) {
      if (_orders.isEmpty) {
        setState(() => _isLoading = true);
      } else {
        setState(() => _isRefreshing = true);
      }
    }

    try {
      final fetchedOrders = await _apiService.fetchAdminOrders();
      if (mounted) {
        setState(() {
          _orders = fetchedOrders;
          _isLoading = false;
          _isRefreshing = false;
          _animSeed++;
        });
      }
    } catch (_) {
      if (mounted && !quiet) {
        setState(() {
          _isLoading = false;
          _isRefreshing = false;
        });
      }
    }
  }

  List<AdminOrder> _filterOrdersByStatus(String tabKey) {
    Iterable<AdminOrder> base;
    if (tabKey == 'NEW' || tabKey == 'NEEDS_RIDER') {
      base = _orders.where((o) => o.needsRider);
    } else if (tabKey == 'PENDING') {
      base = _orders.where((o) => o.isPendingOffer);
    } else if (tabKey == 'REVIEW') {
      base = _orders.where((o) => o.needsDispatchReview);
    } else if (tabKey == 'ACTIVE') {
      base = _orders.where((o) => o.hasRider && !o.isClosed);
    } else if (tabKey == 'DELIVERED') {
      base = _orders.where((o) => o.status == 'DELIVERED');
    } else {
      base = _orders;
    }

    if (_searchQuery.trim().isEmpty) return base.toList();
    final q = _searchQuery.toLowerCase();
    return base.where((o) {
      return o.orderNumber.toLowerCase().contains(q) ||
          o.restaurantName.toLowerCase().contains(q) ||
          o.customerName.toLowerCase().contains(q) ||
          (o.deliveryPartnerName ?? '').toLowerCase().contains(q);
    }).toList();
  }

  void _openDispatchDialog(AdminOrder order) async {
    final res = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => OrderDispatchDialog(
        order: order,
        onAssigned: () => _loadOrders(quiet: false),
      ),
    );
    if (res == true) {
      _loadOrders(quiet: false);
    }
  }

  Color _statusTextColor(String status) {
    switch (status) {
      case 'DELIVERED':
        return AppTheme.successText;
      case 'CANCELLED':
        return AppTheme.errorText;
      case 'OUT_FOR_DELIVERY':
        return AppTheme.secondaryAccent;
      case 'READY_FOR_PICKUP':
      case 'RIDER_ASSIGNED':
        return AppTheme.infoText;
      default:
        return AppTheme.warningText;
    }
  }

  Color _statusBgColor(String status) {
    switch (status) {
      case 'DELIVERED':
        return AppTheme.successBg;
      case 'CANCELLED':
        return AppTheme.errorBg;
      case 'OUT_FOR_DELIVERY':
      case 'READY_FOR_PICKUP':
      case 'RIDER_ASSIGNED':
        return AppTheme.infoBg;
      default:
        return AppTheme.warningBg;
    }
  }

  Widget _buildBody() {
    final needsRiderCount = _orders.where((o) => o.needsRider).length;
    final pendingOfferCount = _orders.where((o) => o.isPendingOffer).length;
    final reviewCount = _orders.where((o) => o.needsDispatchReview).length;
    final activeWithRiderCount = _orders.where((o) => o.hasRider && !o.isClosed).length;
    final deliveredCount = _orders.where((o) => o.status == 'DELIVERED').length;
    final cancelledCount = _orders.where((o) => o.status == 'CANCELLED').length;
    final filtered = _filterOrdersByStatus(_selectedTab);

    return Column(
      children: [
        if (widget.embedded)
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 560;
              return Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: compact ? 14 : 24, vertical: 12),
                decoration: const BoxDecoration(
                  color: AppTheme.surfaceColor,
                  border: Border(bottom: BorderSide(color: AppTheme.borderLight)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.delivery_dining, color: AppTheme.secondaryAccent, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('LIVE ORDER DISPATCH', style: TextStyle(color: AppTheme.textPrimary, fontSize: 15, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                          if (!compact)
                            const Text('Real-time SSE dispatch queue & manual rider reassignment', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: AppTheme.successBg, borderRadius: BorderRadius.circular(12)),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.wifi_tethering, size: 12, color: AppTheme.successText),
                          SizedBox(width: 4),
                          Text('SSE LIVE', style: TextStyle(color: AppTheme.successText, fontSize: 10, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      icon: const Icon(Icons.refresh, color: AppTheme.textPrimary),
                      onPressed: () => _loadOrders(quiet: false),
                      tooltip: 'Refresh Orders',
                    ),
                  ],
                ),
              );
            },
          ),
        TopSyncProgressBar(active: _isRefreshing, label: 'Syncing live order queue...'),
        Expanded(
          child: _isLoading && _orders.isEmpty
              ? const DarkPulseLoader(
                  message: 'Connecting to live order dispatch feed...',
                  subMessage: 'Fetching orders needing riders & in-transit deliveries',
                )
              : RefreshIndicator(
                  color: AppTheme.secondaryAccent,
                  backgroundColor: AppTheme.surfaceColor,
                  onRefresh: () => _loadOrders(quiet: false),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: WebPageBody(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // LIVE ORDER PIPELINE GRAPHS
                          ResponsiveSplitRow(
                            breakpoint: 880,
                            left: AnimatedBarKpiGraph(
                              title: 'Live Dispatch Pipeline',
                              subtitle: 'Real-time order distribution across fulfillment stages',
                              animationSeed: _animSeed,
                              chartHeight: 148,
                              badgeText: '${_orders.length} Orders',
                              items: [
                                GraphBarItem(
                                  label: 'Needs Rider',
                                  value: needsRiderCount.toDouble(),
                                  displayValue: '$needsRiderCount',
                                  color: AppTheme.errorText,
                                ),
                                GraphBarItem(
                                  label: 'Offer Pending',
                                  value: pendingOfferCount.toDouble(),
                                  displayValue: '$pendingOfferCount',
                                  color: AppTheme.infoText,
                                ),
                                GraphBarItem(
                                  label: 'With Rider',
                                  value: activeWithRiderCount.toDouble(),
                                  displayValue: '$activeWithRiderCount',
                                  color: AppTheme.secondaryAccent,
                                ),
                                if (reviewCount > 0)
                                  GraphBarItem(
                                    label: 'Needs Review',
                                    value: reviewCount.toDouble(),
                                    displayValue: '$reviewCount',
                                    color: AppTheme.warningText,
                                  ),
                                GraphBarItem(
                                  label: 'Delivered',
                                  value: deliveredCount.toDouble(),
                                  displayValue: '$deliveredCount',
                                  color: AppTheme.successText,
                                ),
                                GraphBarItem(
                                  label: 'Cancelled',
                                  value: cancelledCount.toDouble(),
                                  displayValue: '$cancelledCount',
                                  color: AppTheme.warningText,
                                ),
                              ],
                            ),
                            right: AnimatedDonutKpiGraph(
                              title: 'Dispatch Status Ratio',
                              subtitle: 'Tap or hover any stage slice',
                              animationSeed: _animSeed,
                              centerTitle: 'Open Queue',
                              centerValue: '${needsRiderCount + pendingOfferCount + activeWithRiderCount + reviewCount}',
                              segments: [
                                DonutSegment(
                                  label: 'Needs Rider',
                                  value: needsRiderCount.toDouble(),
                                  displayValue: '$needsRiderCount',
                                  color: AppTheme.errorText,
                                ),
                                DonutSegment(
                                  label: 'Offer Pending',
                                  value: pendingOfferCount.toDouble(),
                                  displayValue: '$pendingOfferCount',
                                  color: AppTheme.infoText,
                                ),
                                DonutSegment(
                                  label: 'With Rider',
                                  value: activeWithRiderCount.toDouble(),
                                  displayValue: '$activeWithRiderCount',
                                  color: AppTheme.secondaryAccent,
                                ),
                                if (reviewCount > 0)
                                  DonutSegment(
                                    label: 'Needs Review',
                                    value: reviewCount.toDouble(),
                                    displayValue: '$reviewCount',
                                    color: AppTheme.warningText,
                                  ),
                                DonutSegment(
                                  label: 'Delivered',
                                  value: deliveredCount.toDouble(),
                                  displayValue: '$deliveredCount',
                                  color: AppTheme.successText,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          // FILTER TABS + SEARCH
                          GlassContainer(
                            borderRadius: 14,
                            padding: const EdgeInsets.all(12),
                            child: ResponsiveSplitRow(
                              breakpoint: 820,
                              leftFlex: 6,
                              rightFlex: 4,
                              left: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    _tabChip('NEEDS_RIDER', 'Needs Rider ($needsRiderCount)', AppTheme.errorText),
                                    _tabChip('PENDING', 'Offer Pending ($pendingOfferCount)', AppTheme.infoText),
                                    if (reviewCount > 0 || _selectedTab == 'REVIEW')
                                      _tabChip('REVIEW', 'Needs Review ($reviewCount)', AppTheme.warningText),
                                    _tabChip('ACTIVE', 'With Rider ($activeWithRiderCount)', AppTheme.secondaryAccent),
                                    _tabChip('DELIVERED', 'Delivered ($deliveredCount)', AppTheme.successText),
                                    _tabChip('ALL', 'All Orders (${_orders.length})', AppTheme.primaryAccent),
                                  ],
                                ),
                              ),
                              right: TextField(
                                decoration: const InputDecoration(
                                  hintText: 'Search order #, restaurant, customer, rider...',
                                  prefixIcon: Icon(Icons.search, size: 18),
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                ),
                                onChanged: (v) => setState(() => _searchQuery = v),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          if (filtered.isEmpty)
                            GlassContainer(
                              borderRadius: 14,
                              padding: const EdgeInsets.all(28),
                              child: const Center(
                                child: Text('No orders in this queue.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                              ),
                            )
                          else
                            ResponsiveGrid(
                              maxColumns: 3,
                              children: filtered.map((order) {
                                final canAssign = !order.isClosed;
                                final statusColor = _statusTextColor(order.status);
                                final statusBg = _statusBgColor(order.status);

                                return GlassContainer(
                                  borderRadius: 14,
                                  padding: const EdgeInsets.all(14),
                                  borderColor: order.needsDispatchReview
                                      ? AppTheme.warningText.withValues(alpha: 0.45)
                                      : (order.needsRider ? AppTheme.errorText.withValues(alpha: 0.45) : AppTheme.borderLight),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '#${order.orderNumber}',
                                              style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.bold),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                            decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(8)),
                                            child: Text(order.isPendingOffer ? 'OFFER PENDING' : order.status,
                                                style: TextStyle(color: statusColor, fontSize: 9, fontWeight: FontWeight.bold)),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  order.restaurantName,
                                                  style: const TextStyle(color: AppTheme.secondaryAccent, fontSize: 13, fontWeight: FontWeight.bold),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                                Text(
                                                  '${order.customerName} (${order.customerPhone})',
                                                  style: const TextStyle(color: AppTheme.textPrimary, fontSize: 11),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                                Text(
                                                  order.deliveryAddress,
                                                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                '\u20B9${order.totalAmount.toStringAsFixed(0)}',
                                                style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold),
                                              ),
                                              Text(
                                                '${order.itemsCount} items \u2022 ${order.distanceKm} km',
                                                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Theme(
                                        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                                        child: ExpansionTile(
                                          tilePadding: EdgeInsets.zero,
                                          childrenPadding: EdgeInsets.zero,
                                          title: const Text(
                                            'Financial Breakdown & Settlement',
                                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.primaryAccent),
                                          ),
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(10),
                                              decoration: BoxDecoration(
                                                color: AppTheme.surfaceElevated,
                                                borderRadius: BorderRadius.circular(10),
                                                border: Border.all(color: AppTheme.borderLight),
                                              ),
                                              child: Column(
                                                children: [
                                                  _buildFinancialRow('Food Subtotal:', '\u20B9${order.foodSubtotal.toStringAsFixed(2)}'),
                                                  _buildFinancialRow('Packaging Charge:', '\u20B9${order.packagingCharge.toStringAsFixed(2)}'),
                                                  _buildFinancialRow('Delivery Fee (${order.distanceKm} km):', '\u20B9${order.deliveryFee.toStringAsFixed(2)}'),
                                                  if (order.longDistanceFee > 0)
                                                    _buildFinancialRow('Long Distance Fee:', '\u20B9${order.longDistanceFee.toStringAsFixed(2)}'),
                                                  _buildFinancialRow('Platform Fee:', '\u20B9${order.platformFee.toStringAsFixed(2)}'),
                                                  _buildFinancialRow('Govt GST Tax:', '\u20B9${order.gstAmount.toStringAsFixed(2)}'),
                                                  if (order.couponDiscount > 0)
                                                    _buildFinancialRow('Coupon (${order.appliedCouponCode}):', '-\u20B9${order.couponDiscount.toStringAsFixed(2)}', isDiscount: true),
                                                  const Divider(height: 10),
                                                  _buildFinancialRow('Total Customer Paid:', '\u20B9${order.totalAmount.toStringAsFixed(2)}', isTotal: true),
                                                  const SizedBox(height: 4),
                                                  Row(
                                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                    children: [
                                                      Text('Hotel Comm: ${order.hotelCommissionPercent}%', style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
                                                      Text('Swiggy Rate: ${order.competitorCommissionPercent}%', style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (order.deliveryPartnerName != null && order.deliveryPartnerName!.isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: AppTheme.surfaceElevated,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(Icons.two_wheeler, size: 14, color: AppTheme.secondaryAccent),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  '${order.isPendingOffer ? "Offer sent to" : "Rider"}: ${order.deliveryPartnerName} (${order.deliveryPartnerPhone ?? "N/A"})',
                                                  style: const TextStyle(color: AppTheme.textPrimary, fontSize: 11, fontWeight: FontWeight.bold),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                      if (order.needsDispatchReview)
                                        const Padding(
                                          padding: EdgeInsets.only(top: 8),
                                          child: Text(
                                            'Pickup or delivery progress is recorded, but no rider is assigned. Verify the order before assigning a rider.',
                                            style: TextStyle(color: AppTheme.warningText, fontSize: 11),
                                          ),
                                        ),
                                      if (canAssign) ...[
                                        const SizedBox(height: 10),
                                        SizedBox(
                                          width: double.infinity,
                                          child: ElevatedButton.icon(
                                            onPressed: () => _openDispatchDialog(order),
                                            icon: const Icon(Icons.delivery_dining, size: 16),
                                            label: Text(
                                              order.isPendingOffer ? 'Send Offer to Another Rider'
                                                  : (order.hasRider ? 'Re-Assign Delivery Partner' : 'Assign Delivery Partner'),
                                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _tabChip(String key, String label, Color accent) {
    final selected = _selectedTab == key;
    return GestureDetector(
      onTap: () => setState(() => _selectedTab = key),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.2) : AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? accent : AppTheme.borderLight),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? accent : AppTheme.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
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
              color: isDiscount ? AppTheme.successText : (isTotal ? AppTheme.secondaryAccent : AppTheme.textPrimary),
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.embedded) return _buildBody();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('LIVE ORDER DISPATCH'),
        backgroundColor: AppTheme.surfaceColor,
        foregroundColor: AppTheme.textPrimary,
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: AppTheme.successBg, borderRadius: BorderRadius.circular(12)),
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
      ),
      body: _buildBody(),
    );
  }
}
