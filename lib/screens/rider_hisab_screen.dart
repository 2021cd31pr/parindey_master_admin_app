import 'package:flutter/material.dart';
import '../models/city.dart';
import '../models/rider_accounting.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_container.dart';
import '../widgets/record_rider_payout_dialog.dart';
import 'rider_detail_history_screen.dart';

class RiderHisabScreen extends StatefulWidget {
  const RiderHisabScreen({super.key});

  @override
  State<RiderHisabScreen> createState() => _RiderHisabScreenState();
}

class _RiderHisabScreenState extends State<RiderHisabScreen> {
  final ApiService _apiService = ApiService();

  List<City> _cities = [];
  AdminAllRidersAccountingResponse? _accountingData;
  bool _isLoading = true;

  // Filters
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
      final summaryFuture = _apiService.fetchRidersAccountingSummary(
        cityId: _selectedCityId,
        status: _selectedStatus,
        fromDate: _fromDate,
        toDate: _toDate,
      );

      final citiesResult = await citiesFuture;
      final summaryResult = await summaryFuture.catchError(
        (_) => AdminAllRidersAccountingResponse(
          overallSummary: RiderOverallSummary(),
          riders: [],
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
      final summaryResult = await _apiService.fetchRidersAccountingSummary(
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

  void _openPayRiderDialog(RiderAccountingItem rider) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => RecordRiderPayoutDialog(
        rider: rider,
        onPayoutRecorded: _fetchSummary,
      ),
    );
  }

  void _openRiderDetailHistory(RiderAccountingItem rider) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => RiderDetailHistoryScreen(
          partnerId: rider.deliveryPartnerId,
          phone: rider.phone,
        ),
      ),
    ).then((_) => _fetchSummary());
  }

  @override
  Widget build(BuildContext context) {
    final summary = _accountingData?.overallSummary ?? RiderOverallSummary();
    final riders = _accountingData?.riders ?? [];

    final filteredRiders = riders.where((r) {
      if (_searchQuery.trim().isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return r.name.toLowerCase().contains(q) || r.phone.contains(q) || r.cityName.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('RIDER HISAB & PAYOUTS'),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0.5,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.textPrimary),
            onPressed: _fetchSummary,
            tooltip: 'Refresh Rider Hisab',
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
                  Text('Calculating rider payout balances...', style: TextStyle(color: AppTheme.textSecondary)),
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
                    // 1. DATE RANGE CHIPS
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

                    // 2. CITY & STATUS FILTERS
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
                                  hint: const Text('All Orders', style: TextStyle(fontSize: 12)),
                                  items: const [
                                    DropdownMenuItem<String?>(
                                      value: null,
                                      child: Text('All Orders', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                    ),
                                    DropdownMenuItem<String?>(value: 'DELIVERED', child: Text('Delivered Only', style: TextStyle(fontSize: 12))),
                                    DropdownMenuItem<String?>(value: 'OUT_FOR_DELIVERY', child: Text('Active Deliveries', style: TextStyle(fontSize: 12))),
                                    DropdownMenuItem<String?>(value: 'CANCELLED', child: Text('Cancelled Orders', style: TextStyle(fontSize: 12))),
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

                    // 3. TOP SUMMARY CARDS (HIGHLIGHTING AMOUNT TO GIVE)
                    const Text('Master Rider Payout Overview', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textPrimary)),
                    const SizedBox(height: 8),

                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      childAspectRatio: 2.1,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      children: [
                        _buildRiderKpiCard(
                          emoji: '🔴',
                          label: 'Amount To Give (Pending)',
                          value: '₹${summary.lifetimePendingAmountToGive.toStringAsFixed(2)}',
                          subLabel: 'Rider ko dene baki hai',
                          bgColor: const Color(0xFFFEF2F2),
                          textColor: AppTheme.errorText,
                          isHighlight: true,
                        ),
                        _buildRiderKpiCard(
                          emoji: '💰',
                          label: 'Earned by Riders',
                          value: '₹${summary.totalDeliveredEarnedPayout.toStringAsFixed(2)}',
                          subLabel: 'Delivered orders payout',
                          bgColor: const Color(0xFFECFDF5),
                          textColor: const Color(0xFF059669),
                        ),
                        _buildRiderKpiCard(
                          emoji: '✅',
                          label: 'Already Paid to Riders',
                          value: '₹${summary.totalPaidToRiders.toStringAsFixed(2)}',
                          subLabel: 'Settled payments',
                          bgColor: const Color(0xFFEEF2FF),
                          textColor: const Color(0xFF4F46E5),
                        ),
                        _buildRiderKpiCard(
                          emoji: '🚚',
                          label: 'In-Transit Estimate',
                          value: '₹${summary.totalActiveInProgressPayout.toStringAsFixed(2)}',
                          subLabel: 'Active orders payout',
                          bgColor: const Color(0xFFFFFBEB),
                          textColor: const Color(0xFFD97706),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // 4. RIDERS LIST
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Onboarded Riders & Payout Balances', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textPrimary)),
                        Text('${filteredRiders.length} Riders', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                      ],
                    ),
                    const SizedBox(height: 8),

                    TextField(
                      decoration: InputDecoration(
                        hintText: 'Search rider name, phone or city...',
                        prefixIcon: const Icon(Icons.search, size: 18, color: AppTheme.textSecondary),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      onChanged: (v) => setState(() => _searchQuery = v),
                    ),
                    const SizedBox(height: 10),

                    if (filteredRiders.isEmpty)
                      GlassContainer(
                        borderRadius: 12,
                        padding: const EdgeInsets.all(20),
                        child: const Center(
                          child: Text('No rider accounting records found.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                        ),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filteredRiders.length,
                        itemBuilder: (ctx, idx) {
                          final rider = filteredRiders[idx];
                          final hasPending = rider.lifetimePendingAmountToGive > 0;

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: GlassContainer(
                              borderRadius: 14,
                              padding: const EdgeInsets.all(12),
                              onTap: () => _openRiderDetailHistory(rider),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        backgroundColor: hasPending ? const Color(0xFFFEF2F2) : AppTheme.successBg,
                                        radius: 18,
                                        child: Icon(
                                          Icons.two_wheeler,
                                          color: hasPending ? AppTheme.errorText : AppTheme.successText,
                                          size: 18,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    rider.name,
                                                    style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.bold),
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: hasPending ? const Color(0xFFFEF2F2) : AppTheme.successBg,
                                                    borderRadius: BorderRadius.circular(6),
                                                  ),
                                                  child: Text(
                                                    'To Give: ₹${rider.lifetimePendingAmountToGive.toStringAsFixed(2)}',
                                                    style: TextStyle(
                                                      color: hasPending ? AppTheme.errorText : AppTheme.successText,
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '📞 ${rider.phone} • ${rider.cityName} (${rider.vehicleNumber.isNotEmpty ? rider.vehicleNumber : "No Vehicle"})',
                                              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Divider(color: AppTheme.borderLight, height: 14),

                                  // Balance Strip & Quick Pay Button
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(child: _buildRiderHisabItem('Earned', '₹${rider.lifetimeEarnedPayout.toStringAsFixed(0)}')),
                                      Expanded(child: _buildRiderHisabItem('Paid', '₹${rider.lifetimePaidToRider.toStringAsFixed(0)}')),
                                      Expanded(child: _buildRiderHisabItem('Orders', '${rider.deliveredOrders} Deliv')),
                                      if (hasPending)
                                        Padding(
                                          padding: const EdgeInsets.only(left: 6),
                                          child: ElevatedButton.icon(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: AppTheme.successText,
                                              foregroundColor: Colors.white,
                                              elevation: 0,
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                            ),
                                            onPressed: () => _openPayRiderDialog(rider),
                                            icon: const Icon(Icons.payments, size: 14),
                                            label: const Text('Pay Rider', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                          ),
                                        ),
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

  Widget _buildRiderKpiCard({
    required String emoji,
    required String label,
    required String value,
    String? subLabel,
    required Color bgColor,
    required Color textColor,
    bool isHighlight = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: isHighlight ? AppTheme.errorText.withValues(alpha: 0.4) : textColor.withValues(alpha: 0.15)),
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
                  style: TextStyle(color: textColor.withValues(alpha: 0.8), fontSize: 10, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
                if (subLabel != null)
                  Text(
                    subLabel,
                    style: TextStyle(color: textColor.withValues(alpha: 0.7), fontSize: 8),
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRiderHisabItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 9), overflow: TextOverflow.ellipsis),
        Text(value, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 11, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
      ],
    );
  }
}
