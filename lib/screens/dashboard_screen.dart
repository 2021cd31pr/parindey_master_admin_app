import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/admin_kpi_response.dart';
import '../providers/admin_provider.dart';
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
  int _animSeed = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    await Provider.of<AdminProvider>(context, listen: false).fetchCities();
    if (mounted) {
      setState(() => _animSeed++);
    }
  }

  Widget _buildBody() {
    return Consumer<AdminProvider>(
      builder: (context, adminProvider, child) {
        final cities = adminProvider.cities;
        final kpis = adminProvider.kpiData;
        final restaurants = adminProvider.currentCityRestaurants;
        final selectedCityId = adminProvider.selectedCityId;
        final error = adminProvider.errorMessage;

        if (adminProvider.isLoading && cities.isEmpty) {
          return const DarkPulseLoader(
            message: 'Loading global analytics & revenue graphs...',
            subMessage: 'Aggregating sales, restaurant ratings & city metrics',
          );
        }

        final totalRest = kpis?.totalRestaurants ?? restaurants.length;
        final activeRest = kpis?.activeRestaurants ?? restaurants.where((r) => r.active).length;
        final inactiveRest = (totalRest - activeRest).clamp(0, totalRest);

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
                    const Icon(Icons.analytics, color: AppTheme.secondaryAccent, size: 22),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('PLATFORM ANALYTICS & REVENUE GRAPHS', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
                          Text('Sales trajectory, top dishes, network status & customer feedback', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh, color: AppTheme.textPrimary),
                      onPressed: _loadData,
                      tooltip: 'Refresh Analytics',
                    ),
                  ],
                ),
              ),
            TopSyncProgressBar(active: adminProvider.isLoading, label: 'Refreshing analytics graphs...'),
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
                            borderColor: AppTheme.errorText.withValues(alpha: 0.4),
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              children: [
                                const Icon(Icons.error_outline, color: AppTheme.errorText),
                                const SizedBox(width: 8),
                                Expanded(child: Text('Backend Connection Issue:\n$error', style: const TextStyle(color: AppTheme.errorText, fontSize: 12))),
                              ],
                            ),
                          ),

                        // SECTION 1: ANIMATED SALES FUNNEL & OPERATIONS DONUT (NO KPI CARDS)
                        ResponsiveSplitRow(
                          breakpoint: 920,
                          left: AnimatedBarKpiGraph(
                            title: 'Sales & Revenue Growth',
                            subtitle: 'Daily, Weekly, Monthly & Cumulative Platform Revenue',
                            animationSeed: _animSeed,
                            chartHeight: 165,
                            badgeText: 'Total \u20B9${(kpis?.totalRevenue ?? 0).toStringAsFixed(0)}',
                            items: [
                              GraphBarItem(label: 'Daily', value: kpis?.dailySales ?? 0, displayValue: '\u20B9${(kpis?.dailySales ?? 0).toStringAsFixed(0)}', color: AppTheme.primaryAccent),
                              GraphBarItem(label: 'Weekly', value: kpis?.weeklySales ?? 0, displayValue: '\u20B9${(kpis?.weeklySales ?? 0).toStringAsFixed(0)}', color: AppTheme.successText),
                              GraphBarItem(label: 'Monthly', value: kpis?.monthlySales ?? 0, displayValue: '\u20B9${(kpis?.monthlySales ?? 0).toStringAsFixed(0)}', color: AppTheme.warningText),
                              GraphBarItem(label: 'All-Time', value: kpis?.totalRevenue ?? 0, displayValue: '\u20B9${(kpis?.totalRevenue ?? 0).toStringAsFixed(0)}', color: AppTheme.secondaryAccent),
                            ],
                          ),
                          right: AnimatedDonutKpiGraph(
                            title: 'Network & Quality Breakdown',
                            subtitle: '${kpis?.totalCities ?? cities.length} Cities \u2022 ${kpis?.openComplaintsCount ?? 0} Open Alerts',
                            animationSeed: _animSeed,
                            centerTitle: 'Avg Rating',
                            centerValue: '${(kpis?.averagePlatformRating ?? 0).toStringAsFixed(1)} \u2605',
                            segments: [
                              DonutSegment(label: 'Active Shops', value: activeRest.toDouble(), displayValue: '$activeRest', color: AppTheme.successText),
                              DonutSegment(label: 'Inactive Shops', value: inactiveRest.toDouble(), displayValue: '$inactiveRest', color: AppTheme.errorText),
                              DonutSegment(label: 'Open Alerts', value: (kpis?.openComplaintsCount ?? 0).toDouble(), displayValue: '${kpis?.openComplaintsCount ?? 0}', color: AppTheme.warningText),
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
                                Text('Recent Complaints (${kpis?.recentComplaints.length ?? 0})', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.bold)),
                                const Divider(height: 16),
                                _buildComplaintsList(kpis?.recentComplaints ?? []),
                              ],
                            ),
                          ),
                          right: GlassContainer(
                            borderRadius: 16,
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Customer Reviews (${kpis?.recentReviews.length ?? 0})', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.bold)),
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
                              const Icon(Icons.location_city, color: AppTheme.secondaryAccent, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: selectedCityId,
                                  dropdownColor: AppTheme.surfaceElevated,
                                  decoration: const InputDecoration(
                                    labelText: 'Select City',
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                  ),
                                  items: cities.map((city) {
                                    return DropdownMenuItem<String>(
                                      value: city.id,
                                      child: Text(city.state.isNotEmpty ? '${city.name}, ${city.state}' : city.name),
                                    );
                                  }).toList(),
                                  onChanged: (newCityId) => adminProvider.setSelectedCityId(newCityId),
                                ),
                              ),
                              const SizedBox(width: 10),
                              ElevatedButton.icon(
                                onPressed: () => showDialog(context: context, builder: (ctx) => const AddCityDialog()).then((_) => _loadData()),
                                icon: const Icon(Icons.add, size: 16),
                                label: const Text('+ City', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              ),
                              if (selectedCityId != null) ...[
                                const SizedBox(width: 8),
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.surfaceElevated),
                                  onPressed: () => showDialog(context: context, builder: (ctx) => AddRestaurantDialog(cityId: selectedCityId)).then((_) => _loadData()),
                                  icon: const Icon(Icons.restaurant, size: 15, color: AppTheme.secondaryAccent),
                                  label: const Text('+ Restaurant', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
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
                              child: Text('No restaurants found in selected city.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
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
                                    MaterialPageRoute(builder: (context) => RestaurantDashboardScreen(restaurant: restaurant)),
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
                                                errorBuilder: (_, _, _) => Container(color: AppTheme.surfaceElevated, child: const Icon(Icons.restaurant, color: AppTheme.textSecondary)),
                                              )
                                            : Container(color: AppTheme.surfaceElevated, child: const Icon(Icons.restaurant, color: AppTheme.textSecondary)),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(restaurant.name, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                                              ),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(color: restaurant.active ? AppTheme.successBg : AppTheme.errorBg, borderRadius: BorderRadius.circular(6)),
                                                child: Text(restaurant.active ? 'ACTIVE' : 'INACTIVE', style: TextStyle(color: restaurant.active ? AppTheme.successText : AppTheme.errorText, fontSize: 9, fontWeight: FontWeight.bold)),
                                              ),
                                            ],
                                          ),
                                          if (restaurant.address.isNotEmpty)
                                            Text(restaurant.address, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
                                          const SizedBox(height: 3),
                                          Row(
                                            children: [
                                              const Icon(Icons.star, size: 12, color: AppTheme.warningText),
                                              const SizedBox(width: 3),
                                              Text('${restaurant.rating} (${restaurant.ratingCount})', style: const TextStyle(color: AppTheme.warningText, fontSize: 10, fontWeight: FontWeight.bold)),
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

  Widget _buildComplaintsList(List<CustomerComplaintKpi> complaints) {
    if (complaints.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(14),
        child: Center(child: Text('No open complaints.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12))),
      );
    }
    return Column(
      children: complaints.take(5).map((c) {
        final isOpen = c.status == 'OPEN';
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: AppTheme.surfaceElevated, borderRadius: BorderRadius.circular(10)),
          child: Row(
            children: [
              Icon(isOpen ? Icons.warning_amber : Icons.check_circle, size: 16, color: isOpen ? AppTheme.errorText : AppTheme.successText),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${c.customerName} \u2022 ${c.restaurantName}', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                    Text('${c.issueType}: ${c.description}', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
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
        child: Center(child: Text('No customer reviews recorded yet.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12))),
      );
    }
    return Column(
      children: reviews.take(5).map((r) {
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: AppTheme.surfaceElevated, borderRadius: BorderRadius.circular(10)),
          child: Row(
            children: [
              const Icon(Icons.star, size: 16, color: AppTheme.warningText),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${r.reviewerName} \u2022 ${r.restaurantName} (${r.rating}\u2605)', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                    Text(r.feedback, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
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
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData, tooltip: 'Refresh Data'),
        ],
      ),
      body: _buildBody(),
    );
  }
}