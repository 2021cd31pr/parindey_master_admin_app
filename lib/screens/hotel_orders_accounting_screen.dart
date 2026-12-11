import 'package:flutter/material.dart';
import '../models/accounting_summary.dart';
import '../models/hotel_orders_accounting_response.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_container.dart';

class HotelOrdersAccountingScreen extends StatefulWidget {
  final String restaurantId;

  const HotelOrdersAccountingScreen({super.key, required this.restaurantId});

  @override
  State<HotelOrdersAccountingScreen> createState() => _HotelOrdersAccountingScreenState();
}

class _HotelOrdersAccountingScreenState extends State<HotelOrdersAccountingScreen> {
  final ApiService _apiService = ApiService();

  AdminHotelAccountingResponse? _accountingData;
  List<HotelOrderItem> _orders = [];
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
    _loadHotelAccounting(page: 0);
  }

  Future<void> _loadHotelAccounting({int page = 0, bool isLoadMore = false}) async {
    if (isLoadMore) {
      setState(() => _isLoadingMore = true);
    } else {
      setState(() {
        _isLoading = true;
        _currentPage = 0;
      });
    }

    try {
      final fetched = await _apiService.fetchHotelOrdersAccounting(
        restaurantId: widget.restaurantId,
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
    _loadHotelAccounting(page: 0);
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
    final summary = _accountingData?.summary ?? AccountingSummary();
    final hotelName = _accountingData?.restaurantName ?? 'Hotel Hisab';
    final cityName = _accountingData?.cityName ?? '';
    final address = _accountingData?.address ?? '';
    final hotelComm = _accountingData?.currentHotelCommissionPercent ?? 18.0;
    final compComm = _accountingData?.effectiveCompetitorCommissionPercent ?? 30.0;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(
          hotelName.toUpperCase(),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0.5,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.textPrimary),
            onPressed: () => _loadHotelAccounting(page: 0),
            tooltip: 'Refresh Orders',
          ),
        ],
      ),
      body: _isLoading && _orders.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppTheme.primaryAccent),
                  SizedBox(height: 16),
                  Text('Loading hotel order settlement ledger...', style: TextStyle(color: AppTheme.textSecondary)),
                ],
              ),
            )
          : RefreshIndicator(
              color: AppTheme.primaryAccent,
              onRefresh: () => _loadHotelAccounting(page: 0),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. HOTEL HEADER BANNER & COMMISSION BADGES
                    GlassContainer(
                      borderRadius: 14,
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  hotelName,
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEEF2FF),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'Commission: $hotelComm% (Swiggy: $compComm%)',
                                  style: const TextStyle(color: Color(0xFF4F46E5), fontSize: 10, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          if (cityName.isNotEmpty || address.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              '$address${address.isNotEmpty ? ", " : ""}$cityName',
                              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 2. DATE & STATUS FILTER BAR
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

                    // 3. STICKY TOP HOTEL HISAB SUMMARY CARD (No Overflow)
                    GlassContainer(
                      borderRadius: 14,
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Hotel Settlement Summary', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textPrimary)),
                          const Divider(color: AppTheme.borderLight, height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _buildSummaryKpi('Our Profit', '₹${summary.totalPlatformProfit.toStringAsFixed(2)}', subText: 'Incl. ₹${summary.totalPackagingCharge.toStringAsFixed(0)} Pkg', isProfit: true),
                              _buildSummaryKpi('Payable to Hotel', '₹${summary.totalPayableToHotel.toStringAsFixed(2)}', isHighlight: true),
                              _buildSummaryKpi('Payable to Rider', '₹${summary.totalPayableToDeliveryBoy.toStringAsFixed(2)}'),
                              _buildSummaryKpi('Govt GST', '₹${summary.totalGstForGovt.toStringAsFixed(2)}'),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Customer Paid: ₹${summary.totalCustomerPaid.toStringAsFixed(0)}',
                                      style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      'Comm Earned: ₹${summary.totalHotelCommissionEarned.toStringAsFixed(0)}',
                                      style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
                                      textAlign: TextAlign.right,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Packing (In Profit): ₹${summary.totalPackagingCharge.toStringAsFixed(0)}',
                                      style: const TextStyle(fontSize: 10, color: Color(0xFF047857), fontWeight: FontWeight.w600),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      'Platform Fee: ₹${summary.totalPlatformFeeCollected.toStringAsFixed(0)}',
                                      style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
                                      textAlign: TextAlign.right,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Orders: ${summary.deliveredOrders} Delivered • ${summary.cancelledOrders} Cancelled',
                                    style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
                                  ),
                                  Text(
                                    '${summary.activeOrders} Active',
                                    style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 4. ORDER HISTORY LIST WITH PAGINATION
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Order History & Order-by-Order Hisab', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textPrimary)),
                        Text('${_accountingData?.totalElements ?? _orders.length} Orders', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                      ],
                    ),
                    const SizedBox(height: 8),

                    if (_orders.isEmpty)
                      GlassContainer(
                        borderRadius: 12,
                        padding: const EdgeInsets.all(20),
                        child: const Center(
                          child: Text('No orders recorded for this hotel in selected time range.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                        ),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _orders.length,
                        itemBuilder: (ctx, idx) {
                          final order = _orders[idx];
                          final isCancelled = order.status == 'CANCELLED';
                          final isDelivered = order.status == 'DELIVERED';

                          final formattedId = order.orderId.length > 8
                              ? order.orderId.substring(0, 8).toUpperCase()
                              : order.orderId;

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: GlassContainer(
                              borderRadius: 14,
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Header: Order ID, Timestamp, Status & Legacy Badges
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '#$formattedId • ${_formatShortTimestamp(order.createdAt)}',
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.textPrimary),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (order.estimatedLegacy) ...[
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                              decoration: BoxDecoration(color: const Color(0xFFFFFBEB), borderRadius: BorderRadius.circular(4)),
                                              child: const Text('Pre-V23', style: TextStyle(color: Color(0xFFD97706), fontSize: 8, fontWeight: FontWeight.bold)),
                                            ),
                                            const SizedBox(width: 4),
                                          ],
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
                                    ],
                                  ),
                                  if (isCancelled) ...[
                                    const SizedBox(height: 4),
                                    const Text('⚠️ Excluded from settlement totals', style: TextStyle(color: AppTheme.errorText, fontSize: 10, fontWeight: FontWeight.bold)),
                                  ],
                                  const Divider(color: AppTheme.borderLight, height: 14),

                                  // Customer & Rider Details
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '👤 ${order.customerName} (${order.customerPhone.isNotEmpty ? order.customerPhone : "N/A"})',
                                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppTheme.textPrimary),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      Text(
                                        '🛵 ${order.deliveryPartnerName ?? "Unassigned"} (${order.distanceKm} km)',
                                        style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text('Items: ${order.itemsSummary}', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                                  const SizedBox(height: 10),

                                  // HIGHLIGHTED 4-COLUMN HISAB ROW
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF8FAFC),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: AppTheme.borderLight),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        _buildHisabCol('Customer Paid', '₹${order.customerPaid.toStringAsFixed(2)}'),
                                        _buildHisabCol('Hotel Payout', '₹${order.payableToHotel.toStringAsFixed(2)}', isHighlight: true),
                                        _buildHisabCol('Rider Payout', '₹${order.payableToDeliveryBoy.toStringAsFixed(2)}'),
                                        _buildHisabCol('Our Profit', '₹${order.platformProfit.toStringAsFixed(2)}', subText: order.packagingCharge > 0 ? 'Incl. ₹${order.packagingCharge.toStringAsFixed(0)} Pkg' : null, isProfit: true),
                                      ],
                                    ),
                                  ),

                                  // EXPANDABLE FULL SETTLEMENT BILL SPLIT
                                  Theme(
                                    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                                    child: ExpansionTile(
                                      tilePadding: EdgeInsets.zero,
                                      childrenPadding: EdgeInsets.zero,
                                      title: const Text('View Full Bill & Settlement Breakdown', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.primaryAccent)),
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(color: AppTheme.borderLight),
                                          ),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              if (order.items.isNotEmpty) ...[
                                                const Text('Itemized Breakdown:', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
                                                ...order.items.map((i) => Padding(
                                                      padding: const EdgeInsets.only(bottom: 2),
                                                      child: Row(
                                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                        children: [
                                                          Text('${i.quantity}x ${i.dishName}', style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
                                                          Text('₹${i.subtotal.toStringAsFixed(2)}', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500)),
                                                        ],
                                                      ),
                                                    )),
                                                const Divider(color: AppTheme.borderLight, height: 10),
                                              ],

                                              _buildSettlementRow('Food Subtotal:', '₹${order.foodSubtotal.toStringAsFixed(2)}'),
                                              _buildSettlementRow('Packaging Charge (In Our Profit):', '₹${order.packagingCharge.toStringAsFixed(2)}'),
                                              _buildSettlementRow('Delivery Fee (${order.distanceKm} km):', '₹${order.deliveryFee.toStringAsFixed(2)}'),
                                              if (order.longDistanceFee > 0)
                                                _buildSettlementRow('Long Distance Fee:', '₹${order.longDistanceFee.toStringAsFixed(2)}'),
                                              _buildSettlementRow('Platform Fee:', '₹${order.platformFee.toStringAsFixed(2)}'),
                                              _buildSettlementRow('Govt GST Tax:', '₹${order.gstForGovt.toStringAsFixed(2)}'),
                                              if (order.couponDiscount > 0)
                                                _buildSettlementRow('Coupon Discount (${order.appliedCouponCode}):', '-₹${order.couponDiscount.toStringAsFixed(2)}', isDiscount: true),
                                              const Divider(color: AppTheme.borderLight, height: 10),
                                              _buildSettlementRow('Customer Total Paid:', '₹${order.customerPaid.toStringAsFixed(2)}', isTotal: true),
                                              const SizedBox(height: 6),
                                              Row(
                                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                children: [
                                                  Text('Hotel Comm (${order.hotelCommissionPercent}%): ₹${order.hotelCommissionEarned.toStringAsFixed(2)}', style: const TextStyle(fontSize: 9, color: AppTheme.textSecondary, fontWeight: FontWeight.bold)),
                                                  Text('Swiggy Rate: ${order.competitorCommissionPercent}%', style: const TextStyle(fontSize: 9, color: AppTheme.textSecondary, fontWeight: FontWeight.bold)),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),

                    // PAGINATION LOAD MORE BUTTON
                    if (_currentPage < _totalPages - 1) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppTheme.primaryAccent),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: _isLoadingMore ? null : () => _loadHotelAccounting(page: _currentPage + 1, isLoadMore: true),
                          child: _isLoadingMore
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryAccent))
                              : Text('Load More Orders (Page ${_currentPage + 2} of $_totalPages)', style: const TextStyle(color: AppTheme.primaryAccent, fontWeight: FontWeight.bold, fontSize: 12)),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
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

  Widget _buildSummaryKpi(String label, String value, {String? subText, bool isProfit = false, bool isHighlight = false}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 9), overflow: TextOverflow.ellipsis),
          Text(
            value,
            style: TextStyle(
              color: isProfit ? const Color(0xFF059669) : (isHighlight ? const Color(0xFF4F46E5) : AppTheme.textPrimary),
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          if (subText != null)
            Text(
              subText,
              style: TextStyle(
                color: isProfit ? const Color(0xFF047857) : AppTheme.textSecondary,
                fontSize: 8.5,
                fontWeight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
    );
  }

  Widget _buildHisabCol(String label, String value, {String? subText, bool isProfit = false, bool isHighlight = false}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 9), overflow: TextOverflow.ellipsis),
          Text(
            value,
            style: TextStyle(
              color: isProfit ? const Color(0xFF059669) : (isHighlight ? const Color(0xFF4F46E5) : AppTheme.textPrimary),
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          if (subText != null)
            Text(
              subText,
              style: TextStyle(
                color: isProfit ? const Color(0xFF047857) : AppTheme.textSecondary,
                fontSize: 8.5,
                fontWeight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
    );
  }

  Widget _buildSettlementRow(String label, String value, {bool isTotal = false, bool isDiscount = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 10, color: isDiscount ? AppTheme.successText : (isTotal ? AppTheme.textPrimary : AppTheme.textSecondary), fontWeight: isTotal ? FontWeight.bold : FontWeight.normal)),
          Text(value, style: TextStyle(fontSize: 10, color: isDiscount ? AppTheme.successText : (isTotal ? AppTheme.primaryAccent : AppTheme.textPrimary), fontWeight: isTotal ? FontWeight.bold : FontWeight.w600)),
        ],
      ),
    );
  }
}
