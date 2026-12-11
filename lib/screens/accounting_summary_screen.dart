import 'package:flutter/material.dart';
import '../models/accounting_summary.dart';
import '../models/city.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_kpi_graphs.dart';
import '../widgets/dark_loading_widgets.dart';
import '../widgets/glass_container.dart';
import '../widgets/web_responsive_layout.dart';
import 'hotel_orders_accounting_screen.dart';

class AccountingSummaryScreen extends StatefulWidget {
  final bool embedded;

  const AccountingSummaryScreen({super.key, this.embedded = false});

  @override
  State<AccountingSummaryScreen> createState() => _AccountingSummaryScreenState();
}

class _AccountingSummaryScreenState extends State<AccountingSummaryScreen> {
  final ApiService _apiService = ApiService();

  List<City> _cities = [];
  AdminAllHotelsAccountingResponse? _accountingData;
  bool _isLoading = true;
  bool _isRefreshing = false;
  int _animSeed = 0;

  String _dateRangeFilter = 'ALL';
  String? _fromDate;
  String? _toDate;
  String? _selectedCityId;
  String? _selectedStatus;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);

    try {
      final citiesFuture = _apiService.fetchCities();
      final summaryFuture = _apiService.fetchAccountingSummary(
        cityId: _selectedCityId,
        status: _selectedStatus,
        fromDate: _fromDate,
        toDate: _toDate,
      );

      final citiesResult = await citiesFuture;
      final summaryResult = await summaryFuture.catchError(
        (_) => AdminAllHotelsAccountingResponse(
          overallSummary: AccountingSummary(),
          hotels: [],
        ),
      );

      if (mounted) {
        setState(() {
          _cities = citiesResult;
          _accountingData = summaryResult;
          _isLoading = false;
          _animSeed++;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchSummary() async {
    setState(() => _isRefreshing = true);
    try {
      final summaryResult = await _apiService.fetchAccountingSummary(
        cityId: _selectedCityId,
        status: _selectedStatus,
        fromDate: _fromDate,
        toDate: _toDate,
      );
      if (mounted) {
        setState(() {
          _accountingData = summaryResult;
          _isRefreshing = false;
          _animSeed++;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isRefreshing = false);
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
    _fetchSummary();
  }

  void _openHotelOrdersAccounting(String restaurantId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => HotelOrdersAccountingScreen(restaurantId: restaurantId),
      ),
    ).then((_) => _fetchSummary());
  }

  Widget _buildBody() {
    final summary = _accountingData?.overallSummary ?? AccountingSummary();
    final hotels = _accountingData?.hotels ?? [];

    final filteredHotels = hotels.where((h) {
      if (_searchQuery.trim().isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return h.restaurantName.toLowerCase().contains(q) || h.cityName.toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        if (widget.embedded)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            decoration: const BoxDecoration(
              color: AppTheme.surfaceColor,
              border: Border(bottom: BorderSide(color: AppTheme.borderLight)),
            ),
            child: Row(
              children: [
                const Icon(Icons.account_balance_wallet, color: AppTheme.primaryAccent, size: 22),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('HOTEL HISAB & PLATFORM ACCOUNTING', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
                      Text('Gross customer collection, hotel payouts, rider payouts & net profit analytics', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh, color: AppTheme.textPrimary),
                  onPressed: _fetchSummary,
                  tooltip: 'Refresh Accounting',
                ),
              ],
            ),
          ),
        TopSyncProgressBar(active: _isRefreshing, label: 'Refreshing financial ledger...'),
        Expanded(
          child: _isLoading && _accountingData == null
              ? const DarkPulseLoader(
                  message: 'Loading financial settlement ledger...',
                  subMessage: 'Aggregating hotel commissions, rider fees & taxes',
                )
              : RefreshIndicator(
                  color: AppTheme.secondaryAccent,
                  backgroundColor: AppTheme.surfaceColor,
                  onRefresh: _fetchSummary,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: WebPageBody(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // FILTERS & SEARCH
                          GlassContainer(
                            borderRadius: 14,
                            padding: const EdgeInsets.all(12),
                            child: ResponsiveSplitRow(
                              breakpoint: 860,
                              leftFlex: 6,
                              rightFlex: 4,
                              left: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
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
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: DropdownButtonFormField<String?>(
                                          initialValue: _selectedCityId,
                                          dropdownColor: AppTheme.surfaceElevated,
                                          decoration: const InputDecoration(
                                            labelText: 'City',
                                            isDense: true,
                                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                          ),
                                          items: [
                                            const DropdownMenuItem<String?>(value: null, child: Text('All Cities')),
                                            ..._cities.map((c) => DropdownMenuItem<String?>(value: c.id, child: Text(c.name))),
                                          ],
                                          onChanged: (v) {
                                            setState(() => _selectedCityId = v);
                                            _fetchSummary();
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: DropdownButtonFormField<String?>(
                                          initialValue: _selectedStatus,
                                          dropdownColor: AppTheme.surfaceElevated,
                                          decoration: const InputDecoration(
                                            labelText: 'Status',
                                            isDense: true,
                                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                          ),
                                          items: const [
                                            DropdownMenuItem<String?>(value: null, child: Text('All Orders')),
                                            DropdownMenuItem<String?>(value: 'DELIVERED', child: Text('Delivered Only')),
                                            DropdownMenuItem<String?>(value: 'CANCELLED', child: Text('Cancelled')),
                                          ],
                                          onChanged: (v) {
                                            setState(() => _selectedStatus = v);
                                            _fetchSummary();
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              right: TextField(
                                decoration: const InputDecoration(
                                  hintText: 'Search restaurant or city...',
                                  prefixIcon: Icon(Icons.search, size: 18),
                                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                ),
                                onChanged: (v) => setState(() => _searchQuery = v),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // ANIMATED ACCOUNTING GRAPHS (REPLACING KPI CARDS)
                          ResponsiveSplitRow(
                            breakpoint: 900,
                            left: AnimatedBarKpiGraph(
                              title: 'Platform Financial Waterfall',
                              subtitle: '${summary.deliveredOrders} delivered / ${summary.totalOrders} total orders',
                              animationSeed: _animSeed,
                              chartHeight: 165,
                              badgeText: 'Profit \u20B9${summary.totalPlatformProfit.toStringAsFixed(0)}',
                              items: [
                                GraphBarItem(
                                  label: 'Customer GMV',
                                  value: summary.totalCustomerPaid,
                                  displayValue: '\u20B9${summary.totalCustomerPaid.toStringAsFixed(0)}',
                                  color: AppTheme.secondaryAccent,
                                ),
                                GraphBarItem(
                                  label: 'To Hotels',
                                  value: summary.totalPayableToHotel,
                                  displayValue: '\u20B9${summary.totalPayableToHotel.toStringAsFixed(0)}',
                                  color: AppTheme.primaryAccent,
                                ),
                                GraphBarItem(
                                  label: 'To Riders',
                                  value: summary.totalPayableToDeliveryBoy,
                                  displayValue: '\u20B9${summary.totalPayableToDeliveryBoy.toStringAsFixed(0)}',
                                  color: AppTheme.warningText,
                                ),
                                GraphBarItem(
                                  label: 'Net Profit',
                                  value: summary.totalPlatformProfit,
                                  displayValue: '\u20B9${summary.totalPlatformProfit.toStringAsFixed(0)}',
                                  color: AppTheme.successText,
                                ),
                              ],
                            ),
                            right: AnimatedDonutKpiGraph(
                              title: 'Settlement Share Breakdown',
                              subtitle: 'Hotel Comm: \u20B9${summary.totalHotelCommissionEarned.toStringAsFixed(0)} \u2022 Pkg: \u20B9${summary.totalPackagingCharge.toStringAsFixed(0)}',
                              animationSeed: _animSeed,
                              centerTitle: 'Net Profit',
                              centerValue: '\u20B9${summary.totalPlatformProfit.toStringAsFixed(0)}',
                              segments: [
                                DonutSegment(
                                  label: 'Hotel Payable',
                                  value: summary.totalPayableToHotel,
                                  displayValue: '\u20B9${summary.totalPayableToHotel.toStringAsFixed(0)}',
                                  color: AppTheme.primaryAccent,
                                ),
                                DonutSegment(
                                  label: 'Rider Payout',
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
                                DonutSegment(
                                  label: 'Platform Profit',
                                  value: summary.totalPlatformProfit,
                                  displayValue: '\u20B9${summary.totalPlatformProfit.toStringAsFixed(0)}',
                                  color: AppTheme.successText,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Restaurant-Wise Settlement Breakdown', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.textPrimary)),
                              Text('${filteredHotels.length} Restaurants', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                            ],
                          ),
                          const SizedBox(height: 10),

                          if (filteredHotels.isEmpty)
                            GlassContainer(
                              borderRadius: 14,
                              padding: const EdgeInsets.all(24),
                              child: const Center(
                                child: Text('No restaurant accounting records found.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                              ),
                            )
                          else
                            ResponsiveGrid(
                              maxColumns: 3,
                              children: filteredHotels.map((hotel) {
                                return GlassContainer(
                                  borderRadius: 14,
                                  padding: const EdgeInsets.all(14),
                                  onTap: () => _openHotelOrdersAccounting(hotel.restaurantId),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          CircleAvatar(
                                            backgroundColor: AppTheme.infoBg,
                                            radius: 18,
                                            child: const Icon(Icons.storefront, color: AppTheme.infoText, size: 18),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  hotel.restaurantName,
                                                  style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.bold),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                                Text(
                                                  '${hotel.cityName} \u2022 ${hotel.deliveredOrders}/${hotel.totalOrders} Orders',
                                                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const Icon(Icons.chevron_right, color: AppTheme.secondaryAccent, size: 18),
                                        ],
                                      ),
                                      const Divider(height: 16),
                                      Row(
                                        children: [
                                          Expanded(child: _hotelMetric('Gross Paid', '\u20B9${hotel.totalCustomerPaid.toStringAsFixed(0)}', AppTheme.textPrimary)),
                                          Expanded(child: _hotelMetric('To Hotel', '\u20B9${hotel.totalPayableToHotel.toStringAsFixed(0)}', AppTheme.primaryAccent)),
                                          Expanded(child: _hotelMetric('Paid Bill', '\u20B9${hotel.lifetimePaidToHotel.toStringAsFixed(0)}', AppTheme.infoText)),
                                          Expanded(child: _hotelMetric('Pending', '\u20B9${hotel.lifetimePendingAmountToGive.toStringAsFixed(0)}', hotel.lifetimePendingAmountToGive > 0 ? AppTheme.warningText : AppTheme.successText)),
                                          Expanded(child: _hotelMetric('Profit', '\u20B9${hotel.totalPlatformProfit.toStringAsFixed(0)}', AppTheme.successText)),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.end,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: AppTheme.successBg,
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.receipt_long, size: 12, color: AppTheme.successText),
                                                SizedBox(width: 4),
                                                Text('Open Hisab & Payout Bills', style: TextStyle(color: AppTheme.successText, fontSize: 10, fontWeight: FontWeight.bold)),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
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

  Widget _hotelMetric(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 9)),
        Text(value, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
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

  @override
  Widget build(BuildContext context) {
    if (widget.embedded) return _buildBody();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('HOTEL HISAB & ACCOUNTING'),
        backgroundColor: AppTheme.surfaceColor,
        foregroundColor: AppTheme.textPrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.textPrimary),
            onPressed: _fetchSummary,
            tooltip: 'Refresh Accounting',
          ),
        ],
      ),
      body: _buildBody(),
    );
  }
}