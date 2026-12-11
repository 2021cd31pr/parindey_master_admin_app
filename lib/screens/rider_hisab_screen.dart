import 'package:flutter/material.dart';
import '../models/city.dart';
import '../models/rider_accounting.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_kpi_graphs.dart';
import '../widgets/dark_loading_widgets.dart';
import '../widgets/glass_container.dart';
import '../widgets/record_rider_payout_dialog.dart';
import '../widgets/web_responsive_layout.dart';
import 'rider_detail_history_screen.dart';

class RiderHisabScreen extends StatefulWidget {
  final bool embedded;

  const RiderHisabScreen({super.key, this.embedded = false});

  @override
  State<RiderHisabScreen> createState() => _RiderHisabScreenState();
}

class _RiderHisabScreenState extends State<RiderHisabScreen> {
  final ApiService _apiService = ApiService();

  List<City> _cities = [];
  AdminAllRidersAccountingResponse? _accountingData;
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
      final summaryResult = await _apiService.fetchRidersAccountingSummary(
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

  void _openPayRiderDialog(RiderAccountingItem rider) async {
    final res = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => RecordRiderPayoutDialog(
        rider: rider,
        onPayoutRecorded: _fetchSummary,
      ),
    );
    if (res == true) {
      _fetchSummary();
    }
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

  Widget _buildBody() {
    final summary = _accountingData?.overallSummary ?? RiderOverallSummary();
    final riders = _accountingData?.riders ?? [];

    final filteredRiders = riders.where((r) {
      if (_searchQuery.trim().isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return r.name.toLowerCase().contains(q) || r.phone.contains(q) || r.cityName.toLowerCase().contains(q);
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
                const Icon(Icons.payments, color: AppTheme.successText, size: 22),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('RIDER HISAB & PAYOUTS', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
                      Text('Live rider earnings, COD offsets, and payout settlement analytics', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh, color: AppTheme.textPrimary),
                  onPressed: _fetchSummary,
                  tooltip: 'Refresh Rider Hisab',
                ),
              ],
            ),
          ),
        TopSyncProgressBar(active: _isRefreshing, label: 'Refreshing rider payout ledger...'),
        Expanded(
          child: _isLoading && _accountingData == null
              ? const DarkPulseLoader(
                  message: 'Loading rider accounting & payouts...',
                  subMessage: 'Calculating lifetime balances & COD collections',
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
                          // FILTER BAR
                          GlassContainer(
                            borderRadius: 14,
                            padding: const EdgeInsets.all(12),
                            child: ResponsiveSplitRow(
                              breakpoint: 840,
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
                                            labelText: 'Order Status',
                                            isDense: true,
                                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                          ),
                                          items: const [
                                            DropdownMenuItem<String?>(value: null, child: Text('All Statuses')),
                                            DropdownMenuItem<String?>(value: 'DELIVERED', child: Text('Delivered')),
                                            DropdownMenuItem<String?>(value: 'OUT_FOR_DELIVERY', child: Text('In Transit')),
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
                                  hintText: 'Search rider name, phone or city...',
                                  prefixIcon: Icon(Icons.search, size: 18),
                                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                ),
                                onChanged: (v) => setState(() => _searchQuery = v),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // ANIMATED RIDER HISAB GRAPHS (REPLACING KPI CARDS)
                          ResponsiveSplitRow(
                            breakpoint: 900,
                            left: AnimatedBarKpiGraph(
                              title: 'Rider Payout Balance Overview',
                              subtitle: '${summary.totalPayoutTransactions} payout transactions across ${summary.totalRiders} riders',
                              animationSeed: _animSeed,
                              chartHeight: 165,
                              badgeText: '${summary.deliveredOrders} Delivered',
                              items: [
                                GraphBarItem(
                                  label: 'Earned (All)',
                                  value: summary.lifetimeEarnedPayout,
                                  displayValue: '\u20B9${summary.lifetimeEarnedPayout.toStringAsFixed(0)}',
                                  color: AppTheme.successText,
                                ),
                                GraphBarItem(
                                  label: 'Already Paid',
                                  value: summary.totalPaidToRiders,
                                  displayValue: '\u20B9${summary.totalPaidToRiders.toStringAsFixed(0)}',
                                  color: AppTheme.primaryAccent,
                                ),
                                GraphBarItem(
                                  label: 'Balance To Give',
                                  value: summary.lifetimePendingAmountToGive,
                                  displayValue: '\u20B9${summary.lifetimePendingAmountToGive.toStringAsFixed(0)}',
                                  color: AppTheme.errorText,
                                ),
                                GraphBarItem(
                                  label: 'In-Transit Est.',
                                  value: summary.totalActiveInProgressPayout,
                                  displayValue: '\u20B9${summary.totalActiveInProgressPayout.toStringAsFixed(0)}',
                                  color: AppTheme.warningText,
                                ),
                              ],
                            ),
                            right: AnimatedDonutKpiGraph(
                              title: 'Settlement vs Pending Distribution',
                              subtitle: 'COD Cash Held: \u20B9${summary.totalCodCashCollectedByRiders.toStringAsFixed(0)}',
                              animationSeed: _animSeed,
                              centerTitle: 'Net Due',
                              centerValue: '\u20B9${summary.lifetimePendingAmountToGive.toStringAsFixed(0)}',
                              segments: [
                                DonutSegment(
                                  label: 'Paid to Riders',
                                  value: summary.totalPaidToRiders,
                                  displayValue: '\u20B9${summary.totalPaidToRiders.toStringAsFixed(0)}',
                                  color: AppTheme.primaryAccent,
                                ),
                                DonutSegment(
                                  label: 'Pending To Give',
                                  value: summary.lifetimePendingAmountToGive,
                                  displayValue: '\u20B9${summary.lifetimePendingAmountToGive.toStringAsFixed(0)}',
                                  color: AppTheme.errorText,
                                ),
                                DonutSegment(
                                  label: 'In-Transit Est.',
                                  value: summary.totalActiveInProgressPayout,
                                  displayValue: '\u20B9${summary.totalActiveInProgressPayout.toStringAsFixed(0)}',
                                  color: AppTheme.warningText,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Onboarded Riders & Payout Balances', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.textPrimary)),
                              Text('${filteredRiders.length} Riders', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                            ],
                          ),
                          const SizedBox(height: 10),

                          if (filteredRiders.isEmpty)
                            GlassContainer(
                              borderRadius: 14,
                              padding: const EdgeInsets.all(24),
                              child: const Center(
                                child: Text('No rider accounting records found.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                              ),
                            )
                          else
                            ResponsiveGrid(
                              maxColumns: 3,
                              children: filteredRiders.map((rider) {
                                final hasPending = rider.lifetimePendingAmountToGive > 0.5;
                                return GlassContainer(
                                  borderRadius: 14,
                                  padding: const EdgeInsets.all(14),
                                  borderColor: hasPending ? AppTheme.errorText.withValues(alpha: 0.35) : AppTheme.borderLight,
                                  onTap: () => _openRiderDetailHistory(rider),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          CircleAvatar(
                                            backgroundColor: hasPending ? AppTheme.errorBg : AppTheme.successBg,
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
                                                Text(
                                                  rider.name,
                                                  style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.bold),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                                Text(
                                                  '${rider.phone} \u2022 ${rider.cityName}',
                                                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: hasPending ? AppTheme.errorBg : AppTheme.successBg,
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              'Due: \u20B9${rider.lifetimePendingAmountToGive.toStringAsFixed(0)}',
                                              style: TextStyle(
                                                color: hasPending ? AppTheme.errorText : AppTheme.successText,
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const Divider(height: 16),
                                      Row(
                                        children: [
                                          Expanded(child: _buildRiderHisabItem('Earned', '\u20B9${rider.lifetimeEarnedPayout.toStringAsFixed(0)}')),
                                          Expanded(child: _buildRiderHisabItem('Paid', '\u20B9${rider.lifetimePaidToRider.toStringAsFixed(0)}')),
                                          Expanded(child: _buildRiderHisabItem('Delivered', '${rider.deliveredOrders}')),
                                          if (hasPending)
                                            ElevatedButton.icon(
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: AppTheme.successText,
                                                foregroundColor: Colors.white,
                                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                              ),
                                              onPressed: () => _openPayRiderDialog(rider),
                                              icon: const Icon(Icons.payments, size: 14),
                                              label: const Text('Pay', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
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

  Widget _buildRiderHisabItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 9)),
        Text(value, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12, fontWeight: FontWeight.bold)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.embedded) return _buildBody();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('RIDER HISAB & PAYOUTS'),
        backgroundColor: AppTheme.surfaceColor,
        foregroundColor: AppTheme.textPrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.textPrimary),
            onPressed: _fetchSummary,
            tooltip: 'Refresh Rider Hisab',
          ),
        ],
      ),
      body: _buildBody(),
    );
  }
}