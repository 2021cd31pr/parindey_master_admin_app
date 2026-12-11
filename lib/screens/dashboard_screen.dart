import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/accounting_summary.dart';
import '../models/admin_kpi_response.dart';
import '../providers/admin_provider.dart';
import '../services/api_service.dart';
import '../services/bill_exporter.dart';
import '../services/pdf_bill_generator.dart';
import '../theme/app_theme.dart';
import '../widgets/add_city_dialog.dart';
import '../widgets/add_restaurant_dialog.dart';
import '../widgets/animated_kpi_graphs.dart';
import '../widgets/dark_loading_widgets.dart';
import '../widgets/glass_container.dart';
import '../widgets/groww_sales_chart.dart';
import '../widgets/web_responsive_layout.dart';
import 'restaurant_dashboard_screen.dart';

class DashboardScreen extends StatefulWidget {
  final bool embedded;

  const DashboardScreen({super.key, this.embedded = false});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final ApiService _apiService = ApiService();
  AdminAllHotelsAccountingResponse? _taxProfitAccounting;
  bool _isLoadingAccounting = false;
  bool _isExportingTaxBill = false;
  String _dateRangeFilter = 'ALL';
  String? _fromDate;
  String? _toDate;
  int _animSeed = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final adminProvider = Provider.of<AdminProvider>(context, listen: false);
    if (mounted) {
      setState(() => _isLoadingAccounting = true);
    }
    final accountingFuture = _apiService
        .fetchAccountingSummary(fromDate: _fromDate, toDate: _toDate)
        .catchError((_) => AdminAllHotelsAccountingResponse(
              overallSummary: AccountingSummary(),
              hotels: const [],
            ));
    await Future.wait([
      adminProvider.fetchCities(),
      accountingFuture.then((res) {
        if (mounted) {
          _taxProfitAccounting = res;
        }
      }),
    ]);
    if (mounted) {
      setState(() {
        _isLoadingAccounting = false;
        _animSeed++;
      });
    }
  }

  Future<void> _setDateFilter(String filterKey) async {
    final now = DateTime.now();
    String? fDate;
    String? tDate;

    if (filterKey == 'TODAY') {
      fDate =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      tDate = fDate;
    } else if (filterKey == 'WEEK') {
      final weekAgo = now.subtract(const Duration(days: 7));
      fDate =
          '${weekAgo.year}-${weekAgo.month.toString().padLeft(2, '0')}-${weekAgo.day.toString().padLeft(2, '0')}';
      tDate =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    } else if (filterKey == 'MONTH') {
      final monthAgo = DateTime(now.year, now.month - 1, now.day);
      fDate =
          '${monthAgo.year}-${monthAgo.month.toString().padLeft(2, '0')}-${monthAgo.day.toString().padLeft(2, '0')}';
      tDate =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    } else if (filterKey == 'CUSTOM') {
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2023),
        lastDate: DateTime.now().add(const Duration(days: 1)),
      );
      if (picked != null) {
        fDate =
            '${picked.start.year}-${picked.start.month.toString().padLeft(2, '0')}-${picked.start.day.toString().padLeft(2, '0')}';
        tDate =
            '${picked.end.year}-${picked.end.month.toString().padLeft(2, '0')}-${picked.end.day.toString().padLeft(2, '0')}';
      } else {
        return;
      }
    }

    setState(() {
      _dateRangeFilter = filterKey;
      _fromDate = fDate;
      _toDate = tDate;
      _isLoadingAccounting = true;
    });

    try {
      final res = await _apiService.fetchAccountingSummary(
        fromDate: _fromDate,
        toDate: _toDate,
      );
      if (mounted) {
        setState(() {
          _taxProfitAccounting = res;
          _isLoadingAccounting = false;
          _animSeed++;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingAccounting = false);
      }
    }
  }

  String _periodLabel() {
    switch (_dateRangeFilter) {
      case 'TODAY':
        return 'Today (${_fromDate ?? ''})';
      case 'WEEK':
        return 'Last 7 Days ($_fromDate to $_toDate)';
      case 'MONTH':
        return 'This Month ($_fromDate to $_toDate)';
      case 'CUSTOM':
        return '$_fromDate to $_toDate';
      default:
        return 'All Time';
    }
  }

  Future<void> _exportGovtTaxBill() async {
    setState(() => _isExportingTaxBill = true);
    try {
      final accounting = _taxProfitAccounting ??
          await _apiService.fetchAccountingSummary(
            fromDate: _fromDate,
            toDate: _toDate,
          );
      final now = DateTime.now();
      final billId =
          'GST-PAR-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-${now.millisecondsSinceEpoch.toString().substring(7)}';
      final bytes = await PdfBillGenerator.buildGovtTaxBillPdf(
        accounting: accounting,
        periodLabel: _periodLabel(),
        scopeLabel: 'All Cities & Restaurants',
        statementId: billId,
      );
      final fileName = '${billId}_govt_tax_bill.pdf';
      final saveResult = await exportPdfBytes(bytes: bytes, fileName: fileName);

      if (!mounted) return;
      setState(() => _isExportingTaxBill = false);

      final s = accounting.overallSummary;
      final cgst = s.totalGstForGovt / 2.0;
      final sgst = s.totalGstForGovt / 2.0;

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppTheme.surfaceColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppTheme.borderLight),
          ),
          title: const Row(
            children: [
              Icon(Icons.verified, color: AppTheme.successText, size: 22),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Govt GST Tax Bill Exported',
                  style: TextStyle(color: AppTheme.textPrimary, fontSize: 16),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Bill ID: $billId',
                  style: const TextStyle(
                      color: AppTheme.secondaryAccent,
                      fontWeight: FontWeight.bold,
                      fontSize: 12)),
              Text('Period: ${_periodLabel()}',
                  style: const TextStyle(
                      color: AppTheme.textSecondary, fontSize: 11)),
              const Divider(height: 16, color: AppTheme.borderLight),
              _billPreviewRow(
                  'Payable to Govt (5% GST):',
                  '\u20B9${s.totalGstForGovt.toStringAsFixed(2)}',
                  AppTheme.purpleText),
              _billPreviewRow('  CGST (2.5%):',
                  '\u20B9${cgst.toStringAsFixed(2)}', AppTheme.infoText),
              _billPreviewRow('  SGST (2.5%):',
                  '\u20B9${sgst.toStringAsFixed(2)}', AppTheme.secondaryAccent),
              _billPreviewRow(
                  'Net Platform Profit:',
                  '\u20B9${s.totalPlatformProfit.toStringAsFixed(2)}',
                  AppTheme.successText),
              _billPreviewRow(
                  'Customer Gross GMV:',
                  '\u20B9${s.totalCustomerPaid.toStringAsFixed(2)}',
                  AppTheme.textPrimary),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  saveResult,
                  style: const TextStyle(
                      color: AppTheme.successText, fontSize: 11),
                ),
              ),
            ],
          ),
          actions: [
            TextButton.icon(
              onPressed: () =>
                  exportPdfBytes(bytes: bytes, fileName: fileName),
              icon: const Icon(Icons.download, size: 16),
              label: const Text('Download Again'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Done'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isExportingTaxBill = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Failed to export Govt Tax Bill: ${e.toString().replaceFirst('Exception: ', '')}'),
            backgroundColor: AppTheme.errorText,
          ),
        );
      }
    }
  }

  Widget _billPreviewRow(String label, String value, Color valueColor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style:
                  const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
          Text(value,
              style: TextStyle(
                  color: valueColor,
                  fontSize: 12,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildBody() {
    return Consumer<AdminProvider>(
      builder: (context, adminProvider, child) {
        final cities = adminProvider.cities;
        final kpis = adminProvider.kpiData;
        final restaurants = adminProvider.currentCityRestaurants;
        final selectedCityId = adminProvider.selectedCityId;
        final error = adminProvider.errorMessage;
        final acctSummary =
            _taxProfitAccounting?.overallSummary ?? AccountingSummary();

        if (adminProvider.isLoading && cities.isEmpty) {
          return const DarkPulseLoader(
            message: 'Loading global analytics & revenue graphs...',
            subMessage: 'Aggregating profit, govt GST taxes & city metrics',
          );
        }

        final totalRest = kpis?.totalRestaurants ?? restaurants.length;
        final activeRest =
            kpis?.activeRestaurants ?? restaurants.where((r) => r.active).length;
        final inactiveRest = (totalRest - activeRest).clamp(0, totalRest);

        final totalProfit = acctSummary.totalPlatformProfit;
        final totalGovtGst = acctSummary.totalGstForGovt;
        final cgst = totalGovtGst / 2.0;
        final sgst = totalGovtGst / 2.0;

        return Column(
          children: [
            if (widget.embedded)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                decoration: const BoxDecoration(
                  color: AppTheme.surfaceColor,
                  border:
                      Border(bottom: BorderSide(color: AppTheme.borderLight)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.analytics,
                        color: AppTheme.secondaryAccent, size: 22),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('PLATFORM ANALYTICS & TAX LEDGER',
                              style: TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold)),
                          Text(
                              'Total profit, govt GST tax liability, revenue graphs & customer insights',
                              style: TextStyle(
                                  color: AppTheme.textSecondary, fontSize: 11)),
                        ],
                      ),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.purpleText,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                      ),
                      onPressed:
                          _isExportingTaxBill ? null : _exportGovtTaxBill,
                      icon: _isExportingTaxBill
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.picture_as_pdf, size: 16),
                      label: const Text('Export Govt Tax Bill',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.refresh,
                          color: AppTheme.textPrimary),
                      onPressed: _loadData,
                      tooltip: 'Refresh Analytics',
                    ),
                  ],
                ),
              ),
            TopSyncProgressBar(
              active: adminProvider.isLoading ||
                  _isLoadingAccounting ||
                  _isExportingTaxBill,
              label: _isExportingTaxBill
                  ? 'Generating Government GST Tax Bill PDF...'
                  : 'Refreshing analytics, profit & tax graphs...',
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppTheme.secondaryAccent,
                backgroundColor: AppTheme.surfaceColor,
                onRefresh: _loadData,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: WebPageBody(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (error != null)
                          GlassContainer(
                            borderRadius: 12,
                            color: AppTheme.errorBg,
                            borderColor:
                                AppTheme.errorText.withValues(alpha: 0.4),
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              children: [
                                const Icon(Icons.error_outline,
                                    color: AppTheme.errorText),
                                const SizedBox(width: 8),
                                Expanded(
                                    child: Text(
                                        'Backend Connection Issue:\n$error',
                                        style: const TextStyle(
                                            color: AppTheme.errorText,
                                            fontSize: 12))),
                              ],
                            ),
                          ),

                        // SECTION 0: PROFIT & GOVT TAX COMPLIANCE BAR + ANIMATED GRAPHS
                        GlassContainer(
                          borderRadius: 14,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          margin: const EdgeInsets.only(bottom: 12),
                          child: Wrap(
                            spacing: 12,
                            runSpacing: 10,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            alignment: WrapAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.account_balance,
                                      size: 16, color: AppTheme.purpleText),
                                  const SizedBox(width: 8),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Total Profit: \u20B9${totalProfit.toStringAsFixed(2)}   \u2022   Govt GST Tax Payable: \u20B9${totalGovtGst.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                            color: AppTheme.textPrimary,
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold),
                                      ),
                                      Text(
                                        'CGST 2.5%: \u20B9${cgst.toStringAsFixed(2)}  +  SGST 2.5%: \u20B9${sgst.toStringAsFixed(2)}  (${_periodLabel()})',
                                        style: const TextStyle(
                                            color: AppTheme.textSecondary,
                                            fontSize: 11),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  _buildDateChip('ALL', 'All Time'),
                                  _buildDateChip('TODAY', 'Today'),
                                  _buildDateChip('WEEK', '7 Days'),
                                  _buildDateChip('MONTH', 'Month'),
                                  _buildDateChip('CUSTOM', 'Custom'),
                                  if (!widget.embedded)
                                    ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppTheme.purpleText,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 8),
                                      ),
                                      onPressed: _isExportingTaxBill
                                          ? null
                                          : _exportGovtTaxBill,
                                      icon: const Icon(Icons.picture_as_pdf,
                                          size: 15),
                                      label: const Text('Export Tax Bill',
                                          style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold)),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        ResponsiveSplitRow(
                          breakpoint: 920,
                          left: AnimatedBarKpiGraph(
                            title: 'Net Profit & Govt GST Breakdown',
                            subtitle:
                                'Total Profit \u20B9${totalProfit.toStringAsFixed(0)} \u2022 Tax to Govt \u20B9${totalGovtGst.toStringAsFixed(0)}',
                            animationSeed: _animSeed,
                            chartHeight: 165,
                            badgeText:
                                'Govt GST \u20B9${totalGovtGst.toStringAsFixed(0)}',
                            items: [
                              GraphBarItem(
                                label: 'Total Profit',
                                value: totalProfit,
                                displayValue:
                                    '\u20B9${totalProfit.toStringAsFixed(0)}',
                                color: AppTheme.successText,
                              ),
                              GraphBarItem(
                                label: 'Govt GST (5%)',
                                value: totalGovtGst,
                                displayValue:
                                    '\u20B9${totalGovtGst.toStringAsFixed(0)}',
                                color: AppTheme.purpleText,
                              ),
                              GraphBarItem(
                                label: 'CGST (2.5%)',
                                value: cgst,
                                displayValue:
                                    '\u20B9${cgst.toStringAsFixed(0)}',
                                color: AppTheme.infoText,
                              ),
                              GraphBarItem(
                                label: 'SGST (2.5%)',
                                value: sgst,
                                displayValue:
                                    '\u20B9${sgst.toStringAsFixed(0)}',
                                color: AppTheme.secondaryAccent,
                              ),
                              GraphBarItem(
                                label: 'Hotel Comm',
                                value: acctSummary.totalHotelCommissionEarned,
                                displayValue:
                                    '\u20B9${acctSummary.totalHotelCommissionEarned.toStringAsFixed(0)}',
                                color: AppTheme.primaryAccent,
                              ),
                            ],
                          ),
                          right: AnimatedDonutKpiGraph(
                            title: 'Revenue Distribution (Tax & Profit)',
                            subtitle:
                                'GMV \u20B9${acctSummary.totalCustomerPaid.toStringAsFixed(0)} \u2022 ${acctSummary.deliveredOrders}/${acctSummary.totalOrders} Orders',
                            animationSeed: _animSeed,
                            centerTitle: 'Net Profit',
                            centerValue:
                                '\u20B9${totalProfit.toStringAsFixed(0)}',
                            segments: [
                              DonutSegment(
                                label: 'Our Profit',
                                value: totalProfit,
                                displayValue:
                                    '\u20B9${totalProfit.toStringAsFixed(0)}',
                                color: AppTheme.successText,
                              ),
                              DonutSegment(
                                label: 'Pay to Govt GST',
                                value: totalGovtGst,
                                displayValue:
                                    '\u20B9${totalGovtGst.toStringAsFixed(0)}',
                                color: AppTheme.purpleText,
                              ),
                              DonutSegment(
                                label: 'Pay to Hotels',
                                value: acctSummary.totalPayableToHotel,
                                displayValue:
                                    '\u20B9${acctSummary.totalPayableToHotel.toStringAsFixed(0)}',
                                color: AppTheme.primaryAccent,
                              ),
                              DonutSegment(
                                label: 'Pay to Riders',
                                value: acctSummary.totalPayableToDeliveryBoy,
                                displayValue:
                                    '\u20B9${acctSummary.totalPayableToDeliveryBoy.toStringAsFixed(0)}',
                                color: AppTheme.warningText,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // SECTION 1: ANIMATED SALES FUNNEL & OPERATIONS DONUT
                        ResponsiveSplitRow(
                          breakpoint: 920,
                          left: AnimatedBarKpiGraph(
                            title: 'Sales & Revenue Growth',
                            subtitle:
                                'Daily, Weekly, Monthly & Cumulative Platform Revenue',
                            animationSeed: _animSeed,
                            chartHeight: 165,
                            badgeText:
                                'Total \u20B9${(kpis?.totalRevenue ?? 0).toStringAsFixed(0)}',
                            items: [
                              GraphBarItem(
                                  label: 'Daily',
                                  value: kpis?.dailySales ?? 0,
                                  displayValue:
                                      '\u20B9${(kpis?.dailySales ?? 0).toStringAsFixed(0)}',
                                  color: AppTheme.primaryAccent),
                              GraphBarItem(
                                  label: 'Weekly',
                                  value: kpis?.weeklySales ?? 0,
                                  displayValue:
                                      '\u20B9${(kpis?.weeklySales ?? 0).toStringAsFixed(0)}',
                                  color: AppTheme.successText),
                              GraphBarItem(
                                  label: 'Monthly',
                                  value: kpis?.monthlySales ?? 0,
                                  displayValue:
                                      '\u20B9${(kpis?.monthlySales ?? 0).toStringAsFixed(0)}',
                                  color: AppTheme.warningText),
                              GraphBarItem(
                                  label: 'All-Time',
                                  value: kpis?.totalRevenue ?? 0,
                                  displayValue:
                                      '\u20B9${(kpis?.totalRevenue ?? 0).toStringAsFixed(0)}',
                                  color: AppTheme.secondaryAccent),
                            ],
                          ),
                          right: AnimatedDonutKpiGraph(
                            title: 'Network & Quality Breakdown',
                            subtitle:
                                '${kpis?.totalCities ?? cities.length} Cities \u2022 ${kpis?.openComplaintsCount ?? 0} Open Alerts',
                            animationSeed: _animSeed,
                            centerTitle: 'Avg Rating',
                            centerValue:
                                '${(kpis?.averagePlatformRating ?? 0).toStringAsFixed(1)} \u2605',
                            segments: [
                              DonutSegment(
                                  label: 'Active Shops',
                                  value: activeRest.toDouble(),
                                  displayValue: '$activeRest',
                                  color: AppTheme.successText),
                              DonutSegment(
                                  label: 'Inactive Shops',
                                  value: inactiveRest.toDouble(),
                                  displayValue: '$inactiveRest',
                                  color: AppTheme.errorText),
                              DonutSegment(
                                  label: 'Open Alerts',
                                  value:
                                      (kpis?.openComplaintsCount ?? 0).toDouble(),
                                  displayValue:
                                      '${kpis?.openComplaintsCount ?? 0}',
                                  color: AppTheme.warningText),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // SECTION 2: GROWW TRAJECTORY + TOP DISHES GRAPH
                        ResponsiveSplitRow(
                          breakpoint: 920,
                          left: GrowwStyleSalesChart(
                            dailySales: kpis?.dailySales ?? 0,
                            weeklySales: kpis?.weeklySales ?? 0,
                            monthlySales: kpis?.monthlySales ?? 0,
                            totalRevenue: kpis?.totalRevenue ?? 0,
                          ),
                          right: AnimatedBarKpiGraph(
                            title: 'Top Performing Dishes',
                            subtitle: 'Order counts across leading menu items',
                            animationSeed: _animSeed,
                            chartHeight: 165,
                            items: (kpis?.topDishes ?? []).take(6).map((d) {
                              return GraphBarItem(
                                label: d.dishName,
                                value: d.orderCount.toDouble(),
                                displayValue: '${d.orderCount}',
                                sublabel: d.restaurantName,
                                color: AppTheme.purpleText,
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // SECTION 3: COMPLAINTS & REVIEWS SIDE-BY-SIDE
                        ResponsiveSplitRow(
                          breakpoint: 920,
                          left: GlassContainer(
                            borderRadius: 16,
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                    'Recent Complaints (${kpis?.recentComplaints.length ?? 0})',
                                    style: const TextStyle(
                                        color: AppTheme.textPrimary,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold)),
                                const Divider(height: 16),
                                _buildComplaintsList(
                                    kpis?.recentComplaints ?? []),
                              ],
                            ),
                          ),
                          right: GlassContainer(
                            borderRadius: 16,
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                    'Customer Reviews (${kpis?.recentReviews.length ?? 0})',
                                    style: const TextStyle(
                                        color: AppTheme.textPrimary,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold)),
                                const Divider(height: 16),
                                _buildReviewsList(kpis?.recentReviews ?? []),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // SECTION 4: CITY EXPLORER & RESTAURANTS
                        GlassContainer(
                          borderRadius: 14,
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              const Icon(Icons.location_city,
                                  color: AppTheme.secondaryAccent, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: selectedCityId,
                                  dropdownColor: AppTheme.surfaceElevated,
                                  decoration: const InputDecoration(
                                    labelText: 'Select City',
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 8),
                                  ),
                                  items: cities.map((city) {
                                    return DropdownMenuItem<String>(
                                      value: city.id,
                                      child: Text(city.state.isNotEmpty
                                          ? '${city.name}, ${city.state}'
                                          : city.name),
                                    );
                                  }).toList(),
                                  onChanged: (newCityId) =>
                                      adminProvider.setSelectedCityId(newCityId),
                                ),
                              ),
                              const SizedBox(width: 10),
                              ElevatedButton.icon(
                                onPressed: () => showDialog(
                                        context: context,
                                        builder: (ctx) => const AddCityDialog())
                                    .then((_) => _loadData()),
                                icon: const Icon(Icons.add, size: 16),
                                label: const Text('+ City',
                                    style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold)),
                              ),
                              if (selectedCityId != null) ...[
                                const SizedBox(width: 8),
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                      backgroundColor:
                                          AppTheme.surfaceElevated),
                                  onPressed: () => showDialog(
                                          context: context,
                                          builder: (ctx) => AddRestaurantDialog(
                                              cityId: selectedCityId))
                                      .then((_) => _loadData()),
                                  icon: const Icon(Icons.restaurant,
                                      size: 15, color: AppTheme.secondaryAccent),
                                  label: const Text('+ Restaurant',
                                      style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.textPrimary)),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        if (restaurants.isEmpty && error == null)
                          const GlassContainer(
                            borderRadius: 14,
                            padding: EdgeInsets.all(24),
                            child: Center(
                              child: Text(
                                  'No restaurants found in selected city.',
                                  style: TextStyle(
                                      color: AppTheme.textSecondary,
                                      fontSize: 12)),
                            ),
                          )
                        else
                          ResponsiveGrid(
                            maxColumns: 3,
                            children: restaurants.map((restaurant) {
                              return GlassContainer(
                                borderRadius: 14,
                                padding: const EdgeInsets.all(14),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (context) =>
                                            RestaurantDashboardScreen(
                                                restaurant: restaurant)),
                                  ).then((_) => _loadData());
                                },
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: SizedBox(
                                        width: 52,
                                        height: 52,
                                        child: restaurant.imageUrl.isNotEmpty
                                            ? Image.network(
                                                restaurant.imageUrl,
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, _, _) =>
                                                    Container(
                                                        color: AppTheme
                                                            .surfaceElevated,
                                                        child: const Icon(
                                                            Icons.restaurant,
                                                            color: AppTheme
                                                                .textSecondary)),
                                              )
                                            : Container(
                                                color: AppTheme.surfaceElevated,
                                                child: const Icon(
                                                    Icons.restaurant,
                                                    color: AppTheme
                                                        .textSecondary)),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(restaurant.name,
                                                    style: const TextStyle(
                                                        color: AppTheme
                                                            .textPrimary,
                                                        fontSize: 14,
                                                        fontWeight:
                                                            FontWeight.bold),
                                                    overflow:
                                                        TextOverflow.ellipsis),
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 6,
                                                        vertical: 2),
                                                decoration: BoxDecoration(
                                                    color: restaurant.active
                                                        ? AppTheme.successBg
                                                        : AppTheme.errorBg,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            6)),
                                                child: Text(
                                                    restaurant.active
                                                        ? 'ACTIVE'
                                                        : 'INACTIVE',
                                                    style: TextStyle(
                                                        color: restaurant.active
                                                            ? AppTheme
                                                                .successText
                                                            : AppTheme
                                                                .errorText,
                                                        fontSize: 9,
                                                        fontWeight:
                                                            FontWeight.bold)),
                                              ),
                                            ],
                                          ),
                                          if (restaurant.address.isNotEmpty)
                                            Text(restaurant.address,
                                                style: const TextStyle(
                                                    color:
                                                        AppTheme.textSecondary,
                                                    fontSize: 11),
                                                maxLines: 1,
                                                overflow:
                                                    TextOverflow.ellipsis),
                                          const SizedBox(height: 3),
                                          Row(
                                            children: [
                                              const Icon(Icons.star,
                                                  size: 12,
                                                  color: AppTheme.warningText),
                                              const SizedBox(width: 3),
                                              Text(
                                                  '${restaurant.rating} (${restaurant.ratingCount})',
                                                  style: const TextStyle(
                                                      color:
                                                          AppTheme.warningText,
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.bold)),
                                            ],
                                          ),
                                        ],
                                      ),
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
      },
    );
  }

  Widget _buildDateChip(String key, String label) {
    final isSelected = _dateRangeFilter == key;
    return GestureDetector(
      onTap: () => _setDateFilter(key),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color:
              isSelected ? AppTheme.purpleText : AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color:
                  isSelected ? AppTheme.purpleText : AppTheme.borderLight),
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

  Widget _buildComplaintsList(List<CustomerComplaintKpi> complaints) {
    if (complaints.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(14),
        child: Center(
            child: Text('No open complaints.',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 12))),
      );
    }
    return Column(
      children: complaints.take(5).map((c) {
        final isOpen = c.status == 'OPEN';
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(10)),
          child: Row(
            children: [
              Icon(isOpen ? Icons.warning_amber : Icons.check_circle,
                  size: 16,
                  color: isOpen ? AppTheme.errorText : AppTheme.successText),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${c.customerName} \u2022 ${c.restaurantName}',
                        style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis),
                    Text('${c.issueType}: ${c.description}',
                        style: const TextStyle(
                            color: AppTheme.textSecondary, fontSize: 11),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildReviewsList(List<CustomerReviewKpi> reviews) {
    if (reviews.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(14),
        child: Center(
            child: Text('No customer reviews recorded yet.',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 12))),
      );
    }
    return Column(
      children: reviews.take(5).map((r) {
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(10)),
          child: Row(
            children: [
              const Icon(Icons.star, size: 16, color: AppTheme.warningText),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        '${r.reviewerName} \u2022 ${r.restaurantName} (${r.rating}\u2605)',
                        style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis),
                    Text(r.feedback,
                        style: const TextStyle(
                            color: AppTheme.textSecondary, fontSize: 11),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.embedded) return _buildBody();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('PARINDEY ANALYTICS'),
        backgroundColor: AppTheme.surfaceColor,
        foregroundColor: AppTheme.textPrimary,
        actions: [
          IconButton(
              icon: const Icon(Icons.picture_as_pdf),
              onPressed: _isExportingTaxBill ? null : _exportGovtTaxBill,
              tooltip: 'Export Govt Tax Bill'),
          IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadData,
              tooltip: 'Refresh Data'),
        ],
      ),
      body: _buildBody(),
    );
  }
}