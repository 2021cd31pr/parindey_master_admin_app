import 'package:flutter/material.dart';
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

  const RiderDetailHistoryScreen({
    super.key,
    required this.partnerId,
    this.phone,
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
        _currentPage = 0;
      });
    }

    try {
      final fetched = await _apiService.fetchRiderDetailAccounting(
        partnerId: widget.partnerId,
        phone: widget.phone,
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
    } catch (_) {
      if (mounted) {
        setState(() {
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
    final summary = _accountingData?.summary ?? RiderAccountingItem(
      deliveryPartnerId: widget.partnerId,
      name: _accountingData?.name ?? 'Rider',
      phone: widget.phone ?? '',
      cityId: '',
      cityName: _accountingData?.cityName ?? '',
      vehicleNumber: _accountingData?.vehicleNumber ?? '',
      active: true,
      available: true,
      rating: 5.0,
    );

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => RecordRiderPayoutDialog(
        rider: summary,
        onPayoutRecorded: () {},
      ),
    );

    if (result == true && mounted) {
      _loadRiderAccounting(page: 0);
    }
  }

  Future<void> _deletePayout(RiderPayoutDto payout) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Undo / Delete Payout Entry?'),
        content: Text('Delete payout entry of ₹${payout.amount.toStringAsFixed(2)} made on ${payout.paidAt}?'),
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
      final dt = DateTime.parse(isoStr);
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
    final riderName = _accountingData?.name ?? 'Rider History';
    final riderPhone = _accountingData?.phone ?? widget.phone ?? '';
    final vehicleNo = _accountingData?.vehicleNumber ?? '';
    final dlNo = _accountingData?.drivingLicenseNumber ?? '';
    final cityName = _accountingData?.cityName ?? '';
    final summary = _accountingData?.summary ?? RiderAccountingItem(
      deliveryPartnerId: widget.partnerId,
      name: riderName,
      phone: riderPhone,
      cityId: '',
      cityName: cityName,
      vehicleNumber: vehicleNo,
      active: true,
      available: true,
      rating: 5.0,
    );

    final pendingAmt = summary.lifetimePendingAmountToGive;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(riderName.toUpperCase()),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0.5,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.textPrimary),
            onPressed: () => _loadRiderAccounting(page: 0),
            tooltip: 'Refresh Ledger',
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
              tabs: const [
                Tab(text: '🚚 Delivery History'),
                Tab(text: '💳 Payment History'),
              ],
            ),
          ),
        ),
      ),
      body: _isLoading && _orders.isEmpty && _payouts.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppTheme.primaryAccent),
                  SizedBox(height: 16),
                  Text('Loading rider payout ledger & history...', style: TextStyle(color: AppTheme.textSecondary)),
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
                    // 1. RIDER PROFILE & 4-METRIC BALANCE CARD
                    GlassContainer(
                      borderRadius: 14,
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: pendingAmt > 0 ? const Color(0xFFFEF2F2) : AppTheme.successBg,
                                radius: 20,
                                child: Icon(Icons.two_wheeler, color: pendingAmt > 0 ? AppTheme.errorText : AppTheme.successText, size: 20),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(riderName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(color: AppTheme.successBg, borderRadius: BorderRadius.circular(6)),
                                          child: Text('📍 $cityName', style: const TextStyle(color: AppTheme.successText, fontSize: 9, fontWeight: FontWeight.bold)),
                                        ),
                                      ],
                                    ),
                                    Text('📞 $riderPhone ${vehicleNo.isNotEmpty ? "• $vehicleNo" : ""} ${dlNo.isNotEmpty ? "(DL: $dlNo)" : ""}', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const Divider(color: AppTheme.borderLight, height: 16),

                          // 4-Metric Balance Strip
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _buildProfileKpi('Earned', '₹${summary.lifetimeEarnedPayout.toStringAsFixed(2)}'),
                              _buildProfileKpi('Already Paid', '₹${summary.lifetimePaidToRider.toStringAsFixed(2)}'),
                              _buildProfileKpi('To Give (Bal)', '₹${summary.lifetimePendingAmountToGive.toStringAsFixed(2)}', isHighlight: true),
                              _buildProfileKpi('In-Transit', '₹${summary.activeInProgressPayout.toStringAsFixed(2)}'),
                            ],
                          ),

                          if (summary.codCashCollectedByRider > 0) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(color: const Color(0xFFFFFBEB), borderRadius: BorderRadius.circular(8)),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('COD Cash Collected: ₹${summary.codCashCollectedByRider.toStringAsFixed(2)}', style: const TextStyle(fontSize: 10, color: Color(0xFFD97706), fontWeight: FontWeight.bold)),
                                  Text('Net Payable After COD: ₹${summary.netPayableAfterCod.toStringAsFixed(2)}', style: const TextStyle(fontSize: 10, color: Color(0xFFD97706), fontWeight: FontWeight.bold)),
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
                              label: Text('Record Payment / Pay Rider (₹${summary.lifetimePendingAmountToGive.toStringAsFixed(2)})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 2. DATE & STATUS CHIPS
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
                                _buildDateChip('CUSTOM', _fromDate != null ? 'Custom' : 'Custom'),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // 3. TAB VIEWS (DELIVERY HISTORY vs PAYMENT HISTORY)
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
                          Text('#$formattedId • ${_formatShortTimestamp(order.createdAt)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.textPrimary)),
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
                          Text('Distance: ${order.distanceKm} km • Items: ${order.itemsSummary}', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10)),
                          Text(
                            'Rider Payout: ₹${order.payableToDeliveryBoy.toStringAsFixed(2)}',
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
                          Text('₹${payout.amount.toStringAsFixed(2)}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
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

  Widget _buildProfileKpi(String label, String value, {bool isHighlight = false}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 9), overflow: TextOverflow.ellipsis),
          Text(
            value,
            style: TextStyle(
              color: isHighlight ? AppTheme.errorText : AppTheme.textPrimary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
