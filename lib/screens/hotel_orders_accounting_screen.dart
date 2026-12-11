import 'package:flutter/material.dart';
import '../models/accounting_summary.dart';
import '../models/hotel_orders_accounting_response.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_kpi_graphs.dart';
import '../widgets/dark_loading_widgets.dart';
import '../widgets/glass_container.dart';
import '../widgets/web_responsive_layout.dart';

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
  bool _isRefreshing = false;
  bool _isLoadingMore = false;
  int _animSeed = 0;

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
    } else if (_accountingData == null) {
      setState(() {
        _isLoading = true;
        _currentPage = 0;
      });
    } else {
      setState(() {
        _isRefreshing = true;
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
            _animSeed++;
          }
          _currentPage = fetched.currentPage;
          _totalPages = fetched.totalPages;
          _isLoading = false;
          _isRefreshing = false;
          _isLoadingMore = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isRefreshing = false;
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
          '${hotelName.toUpperCase()} - HISAB',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppTheme.surfaceColor,
        foregroundColor: AppTheme.textPrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.textPrimary),
            onPressed: () => _loadHotelAccounting(page: 0),
            tooltip: 'Refresh Orders',
          ),
        ],
      ),
      body: Column(
        children: [
          TopSyncProgressBar(active: _isRefreshing, label: 'Refreshing hotel order settlement...'),
          Expanded(
            child: _isLoading && _orders.isEmpty
                ? const DarkPulseLoader(
                    message: 'Loading hotel order settlement ledger...',
                    subMessage: 'Syncing commission splits & per-order breakdowns',
                  )
                : RefreshIndicator(
                    color: AppTheme.secondaryAccent,
                    backgroundColor: AppTheme.surfaceColor,
                    onRefresh: () => _loadHotelAccounting(page: 0),
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: WebPageBody(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // TOP SPLIT: HOTEL INFO + FILTERS | ANIMATED SETTLEMENT GRAPHS
                            ResponsiveSplitRow(
                              breakpoint: 920,
                              leftFlex: 5,
                              rightFlex: 7,
                              left: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  GlassContainer(
                                    borderRadius: 16,
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                hotelName,
                                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: AppTheme.infoBg,
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                'Comm: $hotelComm% (Swiggy: $compComm%)',
                                                style: const TextStyle(color: AppTheme.infoText, fontSize: 10, fontWeight: FontWeight.bold),
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (cityName.isNotEmpty || address.isNotEmpty) ...[
                                          const SizedBox(height: 5),
                                          Text(
                                            '$address${address.isNotEmpty ? ", " : ""}$cityName',
                                            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                                          ),
                                        ],
                                        const SizedBox(height: 10),
                                        Text(
                                          'Orders: ${summary.deliveredOrders} Delivered \u2022 ${summary.activeOrders} Active \u2022 ${summary.cancelledOrders} Cancelled',
                                          style: const TextStyle(color: AppTheme.secondaryAccent, fontSize: 11, fontWeight: FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  GlassContainer(
                                    borderRadius: 14,
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            const Icon(Icons.filter_list, size: 15, color: AppTheme.secondaryAccent),
                                            const SizedBox(width: 6),
                                            const Text('Settlement Timeframe', style: TextStyle(color: AppTheme.textPrimary, fontSize: 12, fontWeight: FontWeight.bold)),
                                            const Spacer(),
                                            DropdownButton<String?>(
                                              value: _selectedStatus,
                                              dropdownColor: AppTheme.surfaceElevated,
                                              underline: const SizedBox.shrink(),
                                              hint: const Text('All Status', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                                              style: const TextStyle(color: AppTheme.textPrimary, fontSize: 11),
                                              items: const [
                                                DropdownMenuItem(value: null, child: Text('All Status')),
                                                DropdownMenuItem(value: 'DELIVERED', child: Text('Delivered')),
                                                DropdownMenuItem(value: 'CANCELLED', child: Text('Cancelled')),
                                              ],
                                              onChanged: (v) {
                                                setState(() => _selectedStatus = v);
                                                _loadHotelAccounting(page: 0);
                                              },
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        SingleChildScrollView(
                                          scrollDirection: Axis.horizontal,
                                          child: Row(
                                            children: [
                                              _buildDateChip('ALL', 'All Time'),
                                              _buildDateChip('TODAY', 'Today'),
                                              _buildDateChip('WEEK', '7 Days'),
                                              _buildDateChip('MONTH', 'This Month'),
                                              _buildDateChip('CUSTOM', 'Custom'),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              right: ResponsiveSplitRow(
                                breakpoint: 600,
                                left: AnimatedBarKpiGraph(
                                  title: 'Hotel Financial Waterfall',
                                  subtitle: 'Profit (incl. \u20B9${summary.totalPackagingCharge.toStringAsFixed(0)} Pkg)',
                                  animationSeed: _animSeed,
                                  chartHeight: 145,
                                  items: [
                                    GraphBarItem(
                                      label: 'Our Profit',
                                      value: summary.totalPlatformProfit,
                                      displayValue: '\u20B9${summary.totalPlatformProfit.toStringAsFixed(0)}',
                                      color: AppTheme.successText,
                                    ),
                                    GraphBarItem(
                                      label: 'To Hotel',
                                      value: summary.totalPayableToHotel,
                                      displayValue: '\u20B9${summary.totalPayableToHotel.toStringAsFixed(0)}',
                                      color: AppTheme.primaryAccent,
                                    ),
                                    GraphBarItem(
                                      label: 'To Rider',
                                      value: summary.totalPayableToDeliveryBoy,
                                      displayValue: '\u20B9${summary.totalPayableToDeliveryBoy.toStringAsFixed(0)}',
                                      color: AppTheme.warningText,
                                    ),
                                    GraphBarItem(
                                      label: 'Govt GST',
                                      value: summary.totalGstForGovt,
                                      displayValue: '\u20B9${summary.totalGstForGovt.toStringAsFixed(0)}',
                                      color: AppTheme.purpleText,
                                    ),
                                  ],
                                ),
                                right: AnimatedDonutKpiGraph(
                                  title: 'GMV Split',
                                  subtitle: 'Platform Fee: \u20B9${summary.totalPlatformFeeCollected.toStringAsFixed(0)}',
                                  animationSeed: _animSeed,
                                  centerTitle: 'Customer GMV',
                                  centerValue: '\u20B9${summary.totalCustomerPaid.toStringAsFixed(0)}',
                                  segments: [
                                    DonutSegment(
                                      label: 'Hotel Payable',
                                      value: summary.totalPayableToHotel,
                                      displayValue: '\u20B9${summary.totalPayableToHotel.toStringAsFixed(0)}',
                                      color: AppTheme.primaryAccent,
                                    ),
                                    DonutSegment(
                                      label: 'Our Profit',
                                      value: summary.totalPlatformProfit,
                                      displayValue: '\u20B9${summary.totalPlatformProfit.toStringAsFixed(0)}',
                                      color: AppTheme.successText,
                                    ),
                                    DonutSegment(
                                      label: 'Rider Share',
                                      value: summary.totalPayableToDeliveryBoy,
                                      displayValue: '\u20B9${summary.totalPayableToDeliveryBoy.toStringAsFixed(0)}',
                                      color: AppTheme.warningText,
                                    ),
                                    DonutSegment(
                                      label: 'Govt GST',
                                      value: summary.totalGstForGovt,
                                      displayValue: '\u20B9${summary.totalGstForGovt.toStringAsFixed(0)}',
                                      color: AppTheme.purpleText,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),

                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Order History & Order-by-Order Hisab', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.textPrimary)),
                                Text('${_accountingData?.totalElements ?? _orders.length} Orders', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                              ],
                            ),
                            const SizedBox(height: 10),

                            if (_orders.isEmpty)
                              GlassContainer(
                                borderRadius: 14,
                                padding: const EdgeInsets.all(24),
                                child: const Center(
                                  child: Text('No orders recorded for this hotel in selected time range.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                                ),
                              )
                            else
                              ResponsiveGrid(
                                maxColumns: 2,
                                children: _orders.map((order) {
                                  final isCancelled = order.status == 'CANCELLED';
                                  final isDelivered = order.status == 'DELIVERED';
                                  final formattedId = order.orderId.length > 8 ? order.orderId.substring(0, 8).toUpperCase() : order.orderId;

                                  return GlassContainer(
                                    borderRadius: 14,
                                    padding: const EdgeInsets.all(14),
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
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                if (order.estimatedLegacy) ...[
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                    decoration: BoxDecoration(color: AppTheme.warningBg, borderRadius: BorderRadius.circular(4)),
                                                    child: const Text('Pre-V23', style: TextStyle(color: AppTheme.warningText, fontSize: 9, fontWeight: FontWeight.bold)),
                                                  ),
                                                  const SizedBox(width: 4),
                                                ],
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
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
                                        const SizedBox(height: 6),
                                        Text(
                                          '${order.customerName} (${order.paymentMethod})',
                                          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                                        ),
                                        const Divider(height: 14),
                                        Row(
                                          children: [
                                            Expanded(child: _orderMetric('Our Profit', '\u20B9${order.platformProfit.toStringAsFixed(0)}', AppTheme.successText)),
                                            Expanded(child: _orderMetric('To Hotel', '\u20B9${order.payableToHotel.toStringAsFixed(0)}', AppTheme.primaryAccent)),
                                            Expanded(child: _orderMetric('To Rider', '\u20B9${order.payableToDeliveryBoy.toStringAsFixed(0)}', AppTheme.warningText)),
                                            Expanded(child: _orderMetric('Customer', '\u20B9${order.customerPaid.toStringAsFixed(0)}', AppTheme.textPrimary)),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Theme(
                                          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                                          child: ExpansionTile(
                                            tilePadding: EdgeInsets.zero,
                                            childrenPadding: EdgeInsets.zero,
                                            title: const Text('Bill & Commission Breakdown', style: TextStyle(color: AppTheme.secondaryAccent, fontSize: 11, fontWeight: FontWeight.w600)),
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.all(10),
                                                decoration: BoxDecoration(
                                                  color: AppTheme.surfaceElevated,
                                                  borderRadius: BorderRadius.circular(10),
                                                ),
                                                child: Column(
                                                  children: [
                                                    _buildSettlementRow('Food Subtotal:', '\u20B9${order.foodSubtotal.toStringAsFixed(2)}'),
                                                    _buildSettlementRow('Packaging Charge:', '\u20B9${order.packagingCharge.toStringAsFixed(2)}'),
                                                    _buildSettlementRow('Delivery + Long Dist:', '\u20B9${(order.deliveryFee + order.longDistanceFee).toStringAsFixed(2)}'),
                                                    _buildSettlementRow('Platform Fee:', '\u20B9${order.platformFee.toStringAsFixed(2)}'),
                                                    _buildSettlementRow('Govt GST Tax:', '\u20B9${order.gstForGovt.toStringAsFixed(2)}'),
                                                    if (order.couponDiscount > 0)
                                                      _buildSettlementRow('Coupon (${order.appliedCouponCode}):', '-\u20B9${order.couponDiscount.toStringAsFixed(2)}', isDiscount: true),
                                                    const Divider(height: 10),
                                                    _buildSettlementRow('Customer Total Paid:', '\u20B9${order.customerPaid.toStringAsFixed(2)}', isTotal: true),
                                                    const SizedBox(height: 4),
                                                    Row(
                                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                      children: [
                                                        Text('Hotel Comm (${order.hotelCommissionPercent}%): \u20B9${order.hotelCommissionEarned.toStringAsFixed(2)}', style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
                                                        Text('Swiggy Rate: ${order.competitorCommissionPercent}%', style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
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
                                  );
                                }).toList(),
                              ),

                            if (_currentPage < _totalPages - 1) ...[
                              const SizedBox(height: 14),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton(
                                  onPressed: _isLoadingMore ? null : () => _loadHotelAccounting(page: _currentPage + 1, isLoadMore: true),
                                  child: _isLoadingMore
                                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.secondaryAccent))
                                      : Text('Load More Orders (Page ${_currentPage + 2} of $_totalPages)', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _orderMetric(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 9)),
        Text(value, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold)),
      ],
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
          color: isSelected ? AppTheme.primaryAccent : AppTheme.surfaceElevated,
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

  Widget _buildSettlementRow(String label, String value, {bool isTotal = false, bool isDiscount = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 10, color: isDiscount ? AppTheme.successText : (isTotal ? AppTheme.textPrimary : AppTheme.textSecondary), fontWeight: isTotal ? FontWeight.bold : FontWeight.normal)),
          Text(value, style: TextStyle(fontSize: 10, color: isDiscount ? AppTheme.successText : (isTotal ? AppTheme.secondaryAccent : AppTheme.textPrimary), fontWeight: isTotal ? FontWeight.bold : FontWeight.w600)),
        ],
      ),
    );
  }
}