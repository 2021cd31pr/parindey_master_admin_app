import 'package:flutter/material.dart';
import '../models/delivery_partner.dart';
import '../models/hotel_orders_accounting_response.dart';
import '../models/rider_accounting.dart';
import '../models/rider_detail_accounting_response.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_container.dart';
import '../widgets/record_rider_payout_dialog.dart';

class RiderDetailHistoryScreen extends StatefulWidget {
  final String partnerId;
  final String? phone;
  final DeliveryPartner? initialPartner;

  const RiderDetailHistoryScreen({
    super.key,
    required this.partnerId,
    this.phone,
    this.initialPartner,
  });

  @override
  State<RiderDetailHistoryScreen> createState() => _RiderDetailHistoryScreenState();
}

class _RiderDetailHistoryScreenState extends State<RiderDetailHistoryScreen>
    with SingleTickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  late TabController _tabController;

  AdminRiderAccountingResponse? _accountingData;
  List<HotelOrderItem> _orders = [];
  List<RiderPayoutDto> _payouts = [];

  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _loadError;

  // Filters
  String _dateRangeFilter = 'ALL';
  String? _fromDate;
  String? _toDate;
  String? _selectedStatus;

  int _currentPage = 0;
  int _totalPages = 1;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadRiderAccounting(page: 0);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadRiderAccounting({int page = 0, bool isLoadMore = false}) async {
    if (isLoadMore) {
      setState(() => _isLoadingMore = true);
    } else {
      setState(() {
        _isLoading = true;
        _loadError = null;
        _currentPage = 0;
      });
    }

    try {
      final fetched = await _apiService.fetchRiderDetailAccounting(
        partnerId: widget.partnerId,
        phone: widget.phone ?? widget.initialPartner?.phone,
        status: _selectedStatus,
        fromDate: _fromDate,
        toDate: _toDate,
        page: page,
        size: 20,
      );

      if (mounted) {
        setState(() {
          _accountingData = fetched;
          if (isLoadMore) {
            _orders.addAll(fetched.orders);
          } else {
            _orders = fetched.orders;
            _payouts = fetched.payouts;
          }
          _currentPage = fetched.currentPage;
          _totalPages = fetched.totalPages;
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadError = e.toString().replaceFirst('Exception: ', '');
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    }
  }

  void _setDateFilter(String filterKey) async {
    final now = DateTime.now();
    String? fDate;
    String? tDate;

    if (filterKey == 'TODAY') {
      fDate = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      tDate = fDate;
    } else if (filterKey == 'WEEK') {
      final weekAgo = now.subtract(const Duration(days: 7));
      fDate = '${weekAgo.year}-${weekAgo.month.toString().padLeft(2, '0')}-${weekAgo.day.toString().padLeft(2, '0')}';
      tDate = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    } else if (filterKey == 'MONTH') {
      final monthAgo = DateTime(now.year, now.month - 1, now.day);
      fDate = '${monthAgo.year}-${monthAgo.month.toString().padLeft(2, '0')}-${monthAgo.day.toString().padLeft(2, '0')}';
      tDate = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    } else if (filterKey == 'CUSTOM') {
      final pickedRange = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2023),
        lastDate: DateTime.now().add(const Duration(days: 1)),
      );
      if (pickedRange != null) {
        fDate = '${pickedRange.start.year}-${pickedRange.start.month.toString().padLeft(2, '0')}-${pickedRange.start.day.toString().padLeft(2, '0')}';
        tDate = '${pickedRange.end.year}-${pickedRange.end.month.toString().padLeft(2, '0')}-${pickedRange.end.day.toString().padLeft(2, '0')}';
      } else {
        return;
      }
    }

    setState(() {
      _dateRangeFilter = filterKey;
      _fromDate = fDate;
      _toDate = tDate;
    });
    _loadRiderAccounting(page: 0);
  }

  void _openRecordPayoutDialog() async {
    final initP = widget.initialPartner;
    final summary = _accountingData?.summary ?? RiderAccountingItem(
      deliveryPartnerId: widget.partnerId,
      name: _accountingData?.name ?? initP?.name ?? 'Rider',
      phone: widget.phone ?? initP?.phone ?? '',
      cityId: initP?.cityId ?? '',
      cityName: _accountingData?.cityName ?? initP?.cityName ?? '',
      vehicleNumber: _accountingData?.vehicleNumber ?? initP?.vehicleNumber ?? '',
      active: initP?.active ?? true,
      available: initP?.available ?? true,
      rating: _accountingData?.rating ?? initP?.rating ?? 5.0,
    );

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => RecordRiderPayoutDialog(
        rider: summary,
        onPayoutRecorded: () {},
      ),
    );

    if (result == true) {
      _loadRiderAccounting(page: 0);
    }
  }

  Future<void> _deletePayout(RiderPayoutDto payout) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Payout Record?'),
        content: Text('Delete payout of \u20B9${payout.amount.toStringAsFixed(2)} (${payout.paymentMode})? Rider balance will increase accordingly.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorText, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _apiService.deleteRiderPayout(
          partnerId: widget.partnerId,
          payoutId: payout.id,
        );
        _loadRiderAccounting(page: 0);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Payout entry deleted successfully.')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to delete payout: $e'), backgroundColor: AppTheme.errorText),
          );
        }
      }
    }
  }

  String _formatShortTimestamp(String isoStr) {
    try {
      final dt = DateTime.parse(isoStr).toLocal();
      final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final ampm = dt.hour >= 12 ? 'PM' : 'AM';
      final minute = dt.minute.toString().padLeft(2, '0');
      return '${dt.day}/${dt.month} $hour:$minute $ampm';
    } catch (_) {
      return isoStr.length > 10 ? isoStr.substring(0, 10) : isoStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    final initP = widget.initialPartner;
    final riderName = _accountingData?.name ?? initP?.name ?? 'Rider KPIs & Hisab';
    final riderPhone = _accountingData?.phone ?? widget.phone ?? initP?.phone ?? '';
    final vehicleNo = _accountingData?.vehicleNumber ?? initP?.vehicleNumber ?? '';
    final dlNo = _accountingData?.drivingLicenseNumber ?? initP?.drivingLicenseNumber ?? '';
    final cityName = _accountingData?.cityName ?? initP?.cityName ?? '';
    final rating = _accountingData?.rating ?? initP?.rating ?? 5.0;
    final isAvailable = _accountingData?.available ?? initP?.available ?? true;

    final summary = _accountingData?.summary ?? RiderAccountingItem(
      deliveryPartnerId: widget.partnerId,
      name: riderName,
      phone: riderPhone,
      cityId: initP?.cityId ?? '',
      cityName: cityName,
      vehicleNumber: vehicleNo,
      active: initP?.active ?? true,
      available: isAvailable,
      rating: rating,
      deliveredOrders: initP?.totalDeliveries ?? 0,
      activeOrders: initP?.activeOrderCount ?? 0,
    );

    final pendingAmt = summary.lifetimePendingAmountToGive;
    final owesRider = pendingAmt > 0.01;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(riderName.toUpperCase(), overflow: TextOverflow.ellipsis),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0.5,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.textPrimary),
            onPressed: () => _loadRiderAccounting(page: 0),
            tooltip: 'Refresh Rider KPIs & Ledger',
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
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              tabs: [
                Tab(text: 'Delivery History (${_orders.length})'),
                Tab(text: 'Payment History (${_payouts.length})'),
              ],
            ),
          ),
        ),
      ),
      body: _isLoading && _accountingData == null
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppTheme.primaryAccent),
                  SizedBox(height: 16),
                  Text('Loading rider delivery KPIs & payout balance...', style: TextStyle(color: AppTheme.textSecondary)),
                ],
              ),
            )
          : RefreshIndicator(
              color: AppTheme.primaryAccent,
              onRefresh: () => _loadRiderAccounting(page: 0),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_loadError != null) ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.errorBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.warning_amber_rounded, color: AppTheme.errorText, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _loadError!,
                                style: const TextStyle(color: AppTheme.errorText, fontSize: 11, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    // 1. RIDER PROFILE + WHAT TO PAY RIDER CARD
                    GlassContainer(
                      borderRadius: 14,
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: owesRider ? const Color(0xFFFEF2F2) : AppTheme.successBg,
                                radius: 20,
                                child: Icon(
                                  Icons.two_wheeler,
                                  color: owesRider ? AppTheme.errorText : AppTheme.successText,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            riderName,
                                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        if (cityName.isNotEmpty)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(color: AppTheme.successBg, borderRadius: BorderRadius.circular(6)),
                                            child: Text(cityName, style: const TextStyle(color: AppTheme.successText, fontSize: 9, fontWeight: FontWeight.bold)),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '$riderPhone${vehicleNo.isNotEmpty ? " \u2022 $vehicleNo" : ""}${dlNo.isNotEmpty ? " (DL: $dlNo)" : ""}',
                                      style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const Divider(color: AppTheme.borderLight, height: 16),

                          // Highlight Banner: Net Amount You Need to Pay This Rider
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: owesRider ? const Color(0xFFFEF2F2) : AppTheme.successBg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: owesRider ? AppTheme.errorText.withValues(alpha: 0.25) : AppTheme.successText.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        owesRider ? 'BALANCE TO PAY RIDER' : 'PAYOUT BALANCE SETTLED',
                                        style: TextStyle(
                                          color: owesRider ? AppTheme.errorText : AppTheme.successText,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.4,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '\u20B9${pendingAmt.toStringAsFixed(2)}',
                                        style: TextStyle(
                                          color: owesRider ? AppTheme.errorText : AppTheme.successText,
                                          fontSize: 22,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      'Earned: \u20B9${summary.lifetimeEarnedPayout.toStringAsFixed(2)}',
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                                    ),
                                    Text(
                                      'Paid: \u20B9${summary.lifetimePaidToRider.toStringAsFixed(2)}',
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.successText),
                                    ),
                                    if (summary.activeInProgressPayout > 0)
                                      Text(
                                        'In-Transit: \u20B9${summary.activeInProgressPayout.toStringAsFixed(2)}',
                                        style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          if (summary.codCashCollectedByRider > 0) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(color: const Color(0xFFFFFBEB), borderRadius: BorderRadius.circular(8)),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      'COD Cash With Rider: \u20B9${summary.codCashCollectedByRider.toStringAsFixed(2)}',
                                      style: const TextStyle(fontSize: 10.5, color: Color(0xFFD97706), fontWeight: FontWeight.bold),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Net After COD: \u20B9${summary.netPayableAfterCod.toStringAsFixed(2)}',
                                    style: const TextStyle(fontSize: 10.5, color: Color(0xFFD97706), fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          const SizedBox(height: 12),

                          // PRIMARY CTA: Record Payment / Pay Rider
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.successText,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: _openRecordPayoutDialog,
                              icon: const Icon(Icons.payments, size: 18),
                              label: Text(
                                'Pay Rider / Record Payment (\u20B9${pendingAmt.toStringAsFixed(2)})',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 2. DELIVERY PERFORMANCE KPIs GRID
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'DELIVERY KPIs',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textSecondary, letterSpacing: 0.4),
                        ),
                        Text(
                          _dateRangeFilter == 'ALL' ? 'All Time' : _dateRangeFilter,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.primaryAccent),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 3,
                      childAspectRatio: 1.55,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      children: [
                        _buildKpiTile(
                          'Delivered',
                          '${summary.deliveredOrders}',
                          'of ${summary.totalOrders} total',
                          AppTheme.successText,
                          Icons.check_circle_outline,
                        ),
                        _buildKpiTile(
                          'Active Orders',
                          '${summary.activeOrders}',
                          'In-transit: \u20B9${summary.activeInProgressPayout.toStringAsFixed(0)}',
                          AppTheme.primaryAccent,
                          Icons.delivery_dining,
                        ),
                        _buildKpiTile(
                          'Distance',
                          '${summary.totalDistanceKm.toStringAsFixed(1)} km',
                          'Total covered',
                          const Color(0xFF0284C7),
                          Icons.route_outlined,
                        ),
                        _buildKpiTile(
                          'Period Earned',
                          '\u20B9${summary.deliveredEarnedPayout.toStringAsFixed(0)}',
                          'Selected range',
                          const Color(0xFF059669),
                          Icons.account_balance_wallet_outlined,
                        ),
                        _buildKpiTile(
                          'Period Paid',
                          '\u20B9${summary.totalPaidToRider.toStringAsFixed(0)}',
                          '${summary.payoutCount} payout(s)',
                          const Color(0xFF4F46E5),
                          Icons.receipt_long_outlined,
                        ),
                        _buildKpiTile(
                          'Rating',
                          '${rating.toStringAsFixed(1)} \u2605',
                          '${summary.cancelledOrders} cancelled',
                          AppTheme.warningText,
                          Icons.star_outline,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // 3. DATE FILTER CHIPS
                    Row(
                      children: [
                        const Icon(Icons.filter_list, size: 16, color: AppTheme.primaryAccent),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _buildDateChip('ALL', 'All Time'),
                                _buildDateChip('TODAY', 'Today'),
                                _buildDateChip('WEEK', '7 Days'),
                                _buildDateChip('MONTH', 'This Month'),
                                _buildDateChip('CUSTOM', _fromDate != null && _dateRangeFilter == 'CUSTOM' ? '$_fromDate to $_toDate' : 'Custom'),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // 4. TAB VIEWS (DELIVERY HISTORY vs PAYMENT HISTORY)
                    SizedBox(
                      height: 550,
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          _buildDeliveryHistoryTab(),
                          _buildPaymentHistoryTab(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildKpiTile(String label, String value, String sub, Color accent, IconData icon) {
    return GlassContainer(
      borderRadius: 12,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 13, color: accent),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 9.5, fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          Text(
            value,
            style: TextStyle(color: accent, fontSize: 15, fontWeight: FontWeight.bold),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            sub,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 9),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryHistoryTab() {
    if (_orders.isEmpty) {
      return GlassContainer(
        borderRadius: 12,
        padding: const EdgeInsets.all(20),
        child: const Center(
          child: Text('No delivery orders found for this rider in selected date range.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: _orders.length,
            itemBuilder: (ctx, idx) {
              final order = _orders[idx];
              final isCancelled = order.status == 'CANCELLED';
              final isDelivered = order.status == 'DELIVERED';

              final formattedId = order.orderId.length > 8 ? order.orderId.substring(0, 8).toUpperCase() : order.orderId;

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                child: GlassContainer(
                  borderRadius: 12,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '#$formattedId \u2022 ${_formatShortTimestamp(order.createdAt)}',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.textPrimary),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: isCancelled ? AppTheme.errorBg : (isDelivered ? AppTheme.successBg : AppTheme.warningBg),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              order.status,
                              style: TextStyle(
                                color: isCancelled ? AppTheme.errorText : (isDelivered ? AppTheme.successText : AppTheme.warningText),
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(color: AppTheme.borderLight, height: 12),

                      Text('Shop: ${order.restaurantName}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppTheme.textPrimary)),
                      Text('Drop: ${order.customerName} (${order.deliveryAddress})', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 6),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Distance: ${order.distanceKm} km \u2022 Items: ${order.itemsSummary}',
                              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Rider Payout: \u20B9${order.payableToDeliveryBoy.toStringAsFixed(2)}',
                            style: const TextStyle(color: Color(0xFF059669), fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        if (_currentPage < _totalPages - 1) ...[
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppTheme.primaryAccent),
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: _isLoadingMore ? null : () => _loadRiderAccounting(page: _currentPage + 1, isLoadMore: true),
              child: _isLoadingMore
                  ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryAccent))
                  : Text('Load More Deliveries (Page ${_currentPage + 2} of $_totalPages)', style: const TextStyle(color: AppTheme.primaryAccent, fontWeight: FontWeight.bold, fontSize: 11)),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPaymentHistoryTab() {
    if (_payouts.isEmpty) {
      return GlassContainer(
        borderRadius: 12,
        padding: const EdgeInsets.all(20),
        child: const Center(
          child: Text('No payment payout transactions recorded for this rider yet.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      itemCount: _payouts.length,
      itemBuilder: (ctx, idx) {
        final payout = _payouts[idx];

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          child: GlassContainer(
            borderRadius: 12,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: AppTheme.successBg,
                  radius: 16,
                  child: Icon(Icons.check, color: AppTheme.successText, size: 16),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('\u20B9${payout.amount.toStringAsFixed(2)}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: const Color(0xFFEEF2FF), borderRadius: BorderRadius.circular(4)),
                            child: Text(payout.paymentMode, style: const TextStyle(color: Color(0xFF4F46E5), fontSize: 9, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text('Paid At: ${_formatShortTimestamp(payout.paidAt)}', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10)),
                      if (payout.referenceNumber != null && payout.referenceNumber!.isNotEmpty)
                        Text('UTR/Ref: ${payout.referenceNumber}', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10)),
                      if (payout.notes != null && payout.notes!.isNotEmpty)
                        Text('Notes: ${payout.notes}', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10)),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: AppTheme.errorText, size: 18),
                  onPressed: () => _deletePayout(payout),
                  tooltip: 'Delete Payout',
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDateChip(String key, String label) {
    final isSelected = _dateRangeFilter == key;
    return GestureDetector(
      onTap: () => _setDateFilter(key),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryAccent : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? AppTheme.primaryAccent : AppTheme.borderLight),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppTheme.textPrimary,
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}