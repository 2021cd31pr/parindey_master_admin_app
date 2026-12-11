import 'package:flutter/material.dart';
import '../models/accounting_summary.dart';
import '../models/city.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_container.dart';
import 'hotel_orders_accounting_screen.dart';

class AccountingSummaryScreen extends StatefulWidget {
  const AccountingSummaryScreen({super.key});

  @override
  State<AccountingSummaryScreen> createState() => _AccountingSummaryScreenState();
}

class _AccountingSummaryScreenState extends State<AccountingSummaryScreen> {
  final ApiService _apiService = ApiService();

  List<City> _cities = [];
  AdminAllHotelsAccountingResponse? _accountingData;
  bool _isLoading = true;

  // Filters
  String _dateRangeFilter = 'ALL'; // 'ALL', 'TODAY', 'WEEK', 'MONTH', 'CUSTOM'
  String? _fromDate;
  String? _toDate;
  String? _selectedCityId;
  String? _selectedStatus; // null = ALL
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
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchSummary() async {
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
        });
      }
    } catch (_) {}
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final summary = _accountingData?.overallSummary ?? AccountingSummary();
    final hotels = _accountingData?.hotels ?? [];

    final filteredHotels = hotels.where((h) {
      if (_searchQuery.trim().isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return h.restaurantName.toLowerCase().contains(q) || h.cityName.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('HOTEL HISAB & ACCOUNTING'),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0.5,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.textPrimary),
            onPressed: _fetchSummary,
            tooltip: 'Refresh Hisab',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppTheme.primaryAccent),
                  SizedBox(height: 16),
                  Text('Calculating overall settlement totals...', style: TextStyle(color: AppTheme.textSecondary)),
                ],
              ),
            )
          : RefreshIndicator(
              color: AppTheme.primaryAccent,
              onRefresh: _fetchSummary,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. DATE RANGE QUICK CHIPS
                    Row(
                      children: [
                        const Icon(Icons.calendar_today, size: 16, color: AppTheme.primaryAccent),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _buildDateChip('ALL', 'All Time'),
                                _buildDateChip('TODAY', 'Today'),
                                _buildDateChip('WEEK', 'Last 7 Days'),
                                _buildDateChip('MONTH', 'This Month'),
                                _buildDateChip('CUSTOM', _fromDate != null ? '$_fromDate to $_toDate' : 'Custom'),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // 2. CITY & STATUS DROPDOWNS
                    GlassContainer(
                      borderRadius: 12,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppTheme.borderLight),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String?>(
                                  value: _selectedCityId,
                                  isExpanded: true,
                                  hint: const Text('All Cities', style: TextStyle(fontSize: 12)),
                                  items: [
                                    const DropdownMenuItem<String?>(
                                      value: null,
                                      child: Text('All Cities', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                    ),
                                    ..._cities.map((city) {
                                      return DropdownMenuItem<String?>(
                                        value: city.id,
                                        child: Text(city.name, style: const TextStyle(fontSize: 12)),
                                      );
                                    }),
                                  ],
                                  onChanged: (v) {
                                    setState(() => _selectedCityId = v);
                                    _fetchSummary();
                                  },
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppTheme.borderLight),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String?>(
                                  value: _selectedStatus,
                                  isExpanded: true,
                                  hint: const Text('All Statuses', style: TextStyle(fontSize: 12)),
                                  items: const [
                                    DropdownMenuItem<String?>(
                                      value: null,
                                      child: Text('All Statuses', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                    ),
                                    DropdownMenuItem<String?>(value: 'DELIVERED', child: Text('Delivered Only', style: TextStyle(fontSize: 12))),
                                    DropdownMenuItem<String?>(value: 'PLACED', child: Text('Placed', style: TextStyle(fontSize: 12))),
                                    DropdownMenuItem<String?>(value: 'OUT_FOR_DELIVERY', child: Text('Out for Delivery', style: TextStyle(fontSize: 12))),
                                    DropdownMenuItem<String?>(value: 'CANCELLED', child: Text('Cancelled', style: TextStyle(fontSize: 12))),
                                  ],
                                  onChanged: (v) {
                                    setState(() => _selectedStatus = v);
                                    _fetchSummary();
                                  },
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 3. TOP 4 PRIMARY FINANCIAL KPI CARDS
                    const Text('Master Financial Hisab Overview', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textPrimary)),
                    const SizedBox(height: 8),

                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      childAspectRatio: 1.85,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      children: [
                        _buildHisabKpiCard(
                          emoji: '🟢',
                          label: 'Parindey Profit',
                          value: '₹${summary.totalPlatformProfit.toStringAsFixed(2)}',
                          subLabel: 'Incl. ₹${summary.totalPackagingCharge.toStringAsFixed(0)} Packing',
                          bgColor: const Color(0xFFECFDF5),
                          textColor: const Color(0xFF059669),
                        ),
                        _buildHisabKpiCard(
                          emoji: '🏨',
                          label: 'Payable to Hotels',
                          value: '₹${summary.totalPayableToHotel.toStringAsFixed(2)}',
                          subLabel: 'Hotel ko dene hai',
                          bgColor: const Color(0xFFEEF2FF),
                          textColor: const Color(0xFF4F46E5),
                        ),
                        _buildHisabKpiCard(
                          emoji: '🛵',
                          label: 'Payable to Riders',
                          value: '₹${summary.totalPayableToDeliveryBoy.toStringAsFixed(2)}',
                          subLabel: 'Rider ko dene hai',
                          bgColor: const Color(0xFFFFFBEB),
                          textColor: const Color(0xFFD97706),
                        ),
                        _buildHisabKpiCard(
                          emoji: '🏛️',
                          label: 'Govt GST Tax',
                          value: '₹${summary.totalGstForGovt.toStringAsFixed(2)}',
                          bgColor: const Color(0xFFF5F3FF),
                          textColor: const Color(0xFF7C3AED),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // SUB-METRICS STRIP
                    GlassContainer(
                      borderRadius: 12,
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _buildMetricItem('Total Orders', '${summary.totalOrders}'),
                              _buildMetricItem('Delivered', '${summary.deliveredOrders}'),
                              _buildMetricItem('Active', '${summary.activeOrders}'),
                              _buildMetricItem('Cancelled', '${summary.cancelledOrders}'),
                            ],
                          ),
                          const Divider(color: AppTheme.borderLight, height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _buildMetricItem('Customer Paid', '₹${summary.totalCustomerPaid.toStringAsFixed(0)}'),
                              _buildMetricItem('Hotel Comm', '₹${summary.totalHotelCommissionEarned.toStringAsFixed(0)}'),
                              _buildMetricItem('Packing (Profit)', '₹${summary.totalPackagingCharge.toStringAsFixed(0)}'),
                              _buildMetricItem('Platform Fee', '₹${summary.totalPlatformFeeCollected.toStringAsFixed(0)}'),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 4. HOTELS BREAKDOWN LIST / TABLE
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Hotels Hisab Breakdown', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textPrimary)),
                        Text('${filteredHotels.length} Hotels', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Search box for hotel filtering
                    TextField(
                      decoration: InputDecoration(
                        hintText: 'Search hotel or city name...',
                        prefixIcon: const Icon(Icons.search, size: 18, color: AppTheme.textSecondary),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      onChanged: (v) => setState(() => _searchQuery = v),
                    ),
                    const SizedBox(height: 10),

                    if (filteredHotels.isEmpty)
                      GlassContainer(
                        borderRadius: 12,
                        padding: const EdgeInsets.all(20),
                        child: const Center(
                          child: Text('No hotel accounting records found.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                        ),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filteredHotels.length,
                        itemBuilder: (ctx, idx) {
                          final hotel = filteredHotels[idx];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: GlassContainer(
                              borderRadius: 12,
                              padding: const EdgeInsets.all(12),
                              onTap: () => _openHotelOrdersAccounting(hotel.restaurantId),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          hotel.restaurantName,
                                          style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.bold),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF1F5F9),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          '📍 ${hotel.cityName}',
                                          style: const TextStyle(color: AppTheme.textPrimary, fontSize: 9, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${hotel.deliveredOrders} Delivered • ${hotel.cancelledOrders} Cancelled (${hotel.totalOrders} total)',
                                    style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                                  ),
                                  const Divider(color: AppTheme.borderLight, height: 14),

                                  // Hisab Split Strip (Flexible Columns prevent RenderFlex Overflow)
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      _buildSubHisab('Customer Paid', '₹${hotel.totalCustomerPaid.toStringAsFixed(0)}'),
                                      _buildSubHisab('Payable Hotel', '₹${hotel.totalPayableToHotel.toStringAsFixed(0)}', isHighlight: true),
                                      _buildSubHisab('Payable Rider', '₹${hotel.totalPayableToDeliveryBoy.toStringAsFixed(0)}'),
                                      _buildSubHisab('Our Profit', '₹${hotel.totalPlatformProfit.toStringAsFixed(0)}', subText: 'Incl. ₹${hotel.totalPackagingCharge.toStringAsFixed(0)} Pkg', isProfit: true),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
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

  Widget _buildHisabKpiCard({
    required String emoji,
    required String label,
    required String value,
    String? subLabel,
    required Color bgColor,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: textColor.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  label,
                  style: TextStyle(color: textColor.withValues(alpha: 0.8), fontSize: 10, fontWeight: FontWeight.w500),
                  overflow: TextOverflow.ellipsis,
                ),
                if (subLabel != null)
                  Text(
                    subLabel,
                    style: TextStyle(color: textColor.withValues(alpha: 0.7), fontSize: 9),
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricItem(String label, String value) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.textPrimary)),
        Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 9)),
      ],
    );
  }

  Widget _buildSubHisab(String label, String value, {String? subText, bool isHighlight = false, bool isProfit = false}) {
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
}
