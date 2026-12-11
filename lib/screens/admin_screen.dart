import 'package:flutter/material.dart';

import '../models/admin_kpi_response.dart';
import '../models/city.dart';
import '../models/restaurant.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/add_city_dialog.dart';
import '../widgets/add_restaurant_dialog.dart';
import '../widgets/animated_kpi_graphs.dart';
import '../widgets/dark_loading_widgets.dart';
import '../widgets/glass_container.dart';
import '../widgets/groww_sales_chart.dart';
import '../widgets/notification_bell_widget.dart';
import '../widgets/web_responsive_layout.dart';
import 'accounting_summary_screen.dart';
import 'admin_order_dispatch_screen.dart';
import 'dashboard_screen.dart';
import 'delivery_partners_screen.dart';
import 'notifications_inbox_screen.dart';
import 'pricing_config_screen.dart';
import 'restaurant_applications_screen.dart';
import 'restaurant_dashboard_screen.dart';
import 'rider_hisab_screen.dart';

class _NavSection {
  final String key;
  final String label;
  final IconData icon;
  final Color accent;

  const _NavSection({
    required this.key,
    required this.label,
    required this.icon,
    required this.accent,
  });
}

class AdminScreen extends StatefulWidget {
  final VoidCallback onLogout;

  const AdminScreen({super.key, required this.onLogout});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final ApiService _apiService = ApiService();

  static const List<_NavSection> _sections = [
    _NavSection(
      key: 'overview',
      label: 'Overview & Cities',
      icon: Icons.dashboard_rounded,
      accent: AppTheme.primaryAccent,
    ),
    _NavSection(
      key: 'dispatch',
      label: 'Live Order Dispatch',
      icon: Icons.delivery_dining,
      accent: AppTheme.warningText,
    ),
    _NavSection(
      key: 'riders',
      label: 'Delivery Partners',
      icon: Icons.two_wheeler,
      accent: AppTheme.secondaryAccent,
    ),
    _NavSection(
      key: 'rider_hisab',
      label: 'Rider Hisab & Payouts',
      icon: Icons.payments,
      accent: AppTheme.successText,
    ),
    _NavSection(
      key: 'hotel_hisab',
      label: 'Hotel Hisab',
      icon: Icons.account_balance_wallet,
      accent: AppTheme.infoText,
    ),
    _NavSection(
      key: 'analytics',
      label: 'Platform Analytics',
      icon: Icons.analytics,
      accent: AppTheme.purpleText,
    ),
    _NavSection(
      key: 'pricing',
      label: 'Pricing & Coupons',
      icon: Icons.settings_suggest,
      accent: AppTheme.primaryAccent,
    ),
    _NavSection(
      key: 'approvals',
      label: 'Shop Approvals',
      icon: Icons.storefront,
      accent: AppTheme.successText,
    ),
    _NavSection(
      key: 'alerts',
      label: 'Notifications',
      icon: Icons.notifications_active,
      accent: AppTheme.secondaryAccent,
    ),
  ];

  int _selectedIndex = 0;

  List<City> _cities = [];
  List<Restaurant> _restaurants = [];
  AdminKpiResponse? _kpis;
  String? _selectedCityId;
  String _searchQuery = '';

  bool _isLoading = true;
  bool _isRefreshing = false;
  String? _errorMessage;
  int _animSeed = 0;

  @override
  void initState() {
    super.initState();
    _fetchData(isInitialLoad: true);
  }

  Future<void> _fetchData({bool isInitialLoad = false}) async {
    if (isInitialLoad && _cities.isEmpty) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    } else {
      setState(() {
        _isRefreshing = true;
        _errorMessage = null;
      });
    }

    try {
      final results = await Future.wait([
        _apiService.fetchCities(),
        _apiService.fetchAdminDashboardKpis().catchError(
          (_) => AdminKpiResponse(
            dailySales: 0,
            weeklySales: 0,
            monthlySales: 0,
            totalRevenue: 0,
            totalCities: 0,
            totalRestaurants: 0,
            activeRestaurants: 0,
            averagePlatformRating: 0,
            totalRatingsCount: 0,
            openComplaintsCount: 0,
            topDishes: [],
            recentComplaints: [],
            recentReviews: [],
          ),
        ),
      ]);

      final citiesResult = results[0] as List<City>;
      final kpisResult = results[1] as AdminKpiResponse;

      List<Restaurant> restaurantsResult = _restaurants;
      String? nextCityId = _selectedCityId;

      if (citiesResult.isNotEmpty) {
        if (nextCityId == null ||
            !citiesResult.any((c) => c.id == nextCityId)) {
          nextCityId = citiesResult.first.id;
        }
        restaurantsResult = await _apiService.fetchRestaurants(nextCityId);
      }

      if (mounted) {
        setState(() {
          _cities = citiesResult;
          _kpis = kpisResult;
          _selectedCityId = nextCityId;
          _restaurants = restaurantsResult;
          _isLoading = false;
          _isRefreshing = false;
          _animSeed++;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
          _isRefreshing = false;
        });
      }
    }
  }

  Future<void> _onCityChanged(String? newCityId) async {
    if (newCityId == null || newCityId == _selectedCityId) return;

    setState(() {
      _selectedCityId = newCityId;
      _isRefreshing = true;
    });

    try {
      final fetchedRestaurants = await _apiService.fetchRestaurants(newCityId);
      if (mounted) {
        setState(() {
          _restaurants = fetchedRestaurants;
          _isRefreshing = false;
          _animSeed++;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isRefreshing = false;
        });
      }
    }
  }

  void _showAddCityDialog() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => const AddCityDialog(),
    ).then((_) => _fetchData(isInitialLoad: false));
  }

  void _showAddRestaurantDialog() {
    if (_selectedCityId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please create or select a city first.')),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AddRestaurantDialog(cityId: _selectedCityId!),
    ).then((_) => _fetchData(isInitialLoad: false));
  }

  void _selectSection(int idx) {
    setState(() {
      _selectedIndex = idx;
      if (idx == 0) {
        _animSeed++;
      }
    });
    if (idx == 0) {
      _fetchData(isInitialLoad: false);
    }
  }

  Widget _buildActiveWorkspace() {
    switch (_selectedIndex) {
      case 0:
        return _buildOverviewWorkspace();
      case 1:
        return const AdminOrderDispatchScreen(embedded: true);
      case 2:
        return const DeliveryPartnersScreen(embedded: true);
      case 3:
        return const RiderHisabScreen(embedded: true);
      case 4:
        return const AccountingSummaryScreen(embedded: true);
      case 5:
        return const DashboardScreen(embedded: true);
      case 6:
        return const PricingConfigScreen(embedded: true);
      case 7:
        return const RestaurantApplicationsScreen(embedded: true);
      case 8:
        return const NotificationsInboxScreen(embedded: true);
      default:
        return _buildOverviewWorkspace();
    }
  }

  Widget _buildOverviewWorkspace() {
    final totalRest = _kpis?.totalRestaurants ?? _restaurants.length;
    final activeRest =
        _kpis?.activeRestaurants ?? _restaurants.where((r) => r.active).length;
    final inactiveRest = (totalRest - activeRest).clamp(0, totalRest);

    final filteredRestaurants = _restaurants.where((r) {
      if (_searchQuery.trim().isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return r.name.toLowerCase().contains(q) ||
          r.address.toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        TopSyncProgressBar(
          active: _isRefreshing,
          label: 'Refreshing real-time dashboard & KPI graphs...',
        ),
        Expanded(
          child: _isLoading && _cities.isEmpty
              ? const DarkPulseLoader(
                  message: 'Loading Parindey Master Control Center...',
                  subMessage:
                      'Fetching live sales, cities, restaurants & KPI graphs',
                )
              : RefreshIndicator(
                  color: AppTheme.secondaryAccent,
                  backgroundColor: AppTheme.surfaceColor,
                  onRefresh: () => _fetchData(isInitialLoad: false),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: WebPageBody(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_errorMessage != null)
                            GlassContainer(
                              borderRadius: 12,
                              color: AppTheme.errorBg,
                              borderColor: AppTheme.errorText.withValues(
                                alpha: 0.4,
                              ),
                              margin: const EdgeInsets.only(bottom: 12),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline,
                                    color: AppTheme.errorText,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Backend Issue: $_errorMessage',
                                      style: const TextStyle(
                                        color: AppTheme.errorText,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                          // 1. ANIMATED PLATFORM KPI GRAPHS (REPLACING KPI CARDS)
                          ResponsiveSplitRow(
                            breakpoint: 940,
                            left: AnimatedBarKpiGraph(
                              title: 'Platform Revenue Performance',
                              subtitle: 'Daily, Weekly, Monthly & Total Platform Revenue (\u20B9)',
                              animationSeed: _animSeed,
                              chartHeight: 165,
                              badgeText:
                                  '${_kpis?.totalCities ?? _cities.length} Cities',
                              items: [
                                GraphBarItem(
                                  label: 'Daily',
                                  value: _kpis?.dailySales ?? 0,
                                  displayValue:
                                      '\u20B9${(_kpis?.dailySales ?? 0).toStringAsFixed(0)}',
                                  color: AppTheme.primaryAccent,
                                ),
                                GraphBarItem(
                                  label: 'Weekly',
                                  value: _kpis?.weeklySales ?? 0,
                                  displayValue:
                                      '\u20B9${(_kpis?.weeklySales ?? 0).toStringAsFixed(0)}',
                                  color: AppTheme.successText,
                                ),
                                GraphBarItem(
                                  label: 'Monthly',
                                  value: _kpis?.monthlySales ?? 0,
                                  displayValue:
                                      '\u20B9${(_kpis?.monthlySales ?? 0).toStringAsFixed(0)}',
                                  color: AppTheme.warningText,
                                ),
                                GraphBarItem(
                                  label: 'Total Rev',
                                  value: _kpis?.totalRevenue ?? 0,
                                  displayValue:
                                      '\u20B9${(_kpis?.totalRevenue ?? 0).toStringAsFixed(0)}',
                                  color: AppTheme.secondaryAccent,
                                ),
                              ],
                            ),
                            right: AnimatedDonutKpiGraph(
                              title: 'Network Health & Rating',
                              subtitle:
                                  '${_kpis?.totalRatingsCount ?? 0} total reviews \u2022 ${_kpis?.openComplaintsCount ?? 0} open alerts',
                              animationSeed: _animSeed,
                              centerTitle: 'Avg Rating',
                              centerValue:
                                  '${(_kpis?.averagePlatformRating ?? 0).toStringAsFixed(1)} \u2605',
                              segments: [
                                DonutSegment(
                                  label: 'Active Restaurants',
                                  value: activeRest.toDouble(),
                                  displayValue: '$activeRest',
                                  color: AppTheme.successText,
                                ),
                                DonutSegment(
                                  label: 'Inactive Shops',
                                  value: inactiveRest.toDouble(),
                                  displayValue: '$inactiveRest',
                                  color: AppTheme.errorText,
                                ),
                                DonutSegment(
                                  label: 'Active Cities',
                                  value: (_kpis?.totalCities ?? _cities.length)
                                      .toDouble(),
                                  displayValue:
                                      '${_kpis?.totalCities ?? _cities.length}',
                                  color: AppTheme.primaryAccent,
                                ),
                                DonutSegment(
                                  label: 'Open Alerts',
                                  value: (_kpis?.openComplaintsCount ?? 0)
                                      .toDouble(),
                                  displayValue:
                                      '${_kpis?.openComplaintsCount ?? 0}',
                                  color: AppTheme.warningText,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          // 2. GROWW TRAJECTORY + TOP DISHES GRAPH
                          ResponsiveSplitRow(
                            breakpoint: 940,
                            left: GrowwStyleSalesChart(
                              dailySales: _kpis?.dailySales ?? 0,
                              weeklySales: _kpis?.weeklySales ?? 0,
                              monthlySales: _kpis?.monthlySales ?? 0,
                              totalRevenue: _kpis?.totalRevenue ?? 0,
                            ),
                            right: AnimatedBarKpiGraph(
                              title: 'Top Dishes Across Platform',
                              subtitle: 'Order frequency across top menu items',
                              animationSeed: _animSeed,
                              chartHeight: 165,
                              items: (_kpis?.topDishes ?? []).take(6).map((d) {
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

                          // 3. CITY SELECTOR + SEARCH + ADD CONTROLS
                          GlassContainer(
                            borderRadius: 14,
                            padding: const EdgeInsets.all(12),
                            child: ResponsiveSplitRow(
                              breakpoint: 860,
                              leftFlex: 6,
                              rightFlex: 4,
                              left: Row(
                                children: [
                                  const Icon(
                                    Icons.location_city,
                                    color: AppTheme.secondaryAccent,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      initialValue: _selectedCityId,
                                      dropdownColor: AppTheme.surfaceElevated,
                                      decoration: const InputDecoration(
                                        labelText: 'Active City',
                                        isDense: true,
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 8,
                                        ),
                                      ),
                                      items: _cities.map((city) {
                                        return DropdownMenuItem<String>(
                                          value: city.id,
                                          child: Text(
                                            city.state.isNotEmpty
                                                ? '${city.name}, ${city.state}'
                                                : city.name,
                                          ),
                                        );
                                      }).toList(),
                                      onChanged: _onCityChanged,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  ElevatedButton.icon(
                                    onPressed: _showAddCityDialog,
                                    icon: const Icon(Icons.add, size: 16),
                                    label: const Text(
                                      '+ City',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppTheme.successText,
                                      foregroundColor: Colors.white,
                                    ),
                                    onPressed: _showAddRestaurantDialog,
                                    icon: const Icon(
                                      Icons.restaurant,
                                      size: 15,
                                    ),
                                    label: const Text(
                                      '+ Restaurant',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              right: TextField(
                                decoration: const InputDecoration(
                                  hintText: 'Filter restaurants by name or address...',
                                  prefixIcon: Icon(Icons.search, size: 18),
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                ),
                                onChanged: (v) =>
                                    setState(() => _searchQuery = v),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Restaurants in Selected City',
                                style: TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                '${filteredRestaurants.length} Restaurants',
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          if (_cities.isEmpty)
                            GlassContainer(
                              borderRadius: 16,
                              padding: const EdgeInsets.all(28),
                              child: Center(
                                child: Column(
                                  children: [
                                    const Text(
                                      "No cities added yet. Click '+ City' to create your first city.",
                                      style: TextStyle(
                                        color: AppTheme.textSecondary,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    ElevatedButton.icon(
                                      onPressed: _showAddCityDialog,
                                      icon: const Icon(Icons.add),
                                      label: const Text('Create First City'),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else if (filteredRestaurants.isEmpty)
                            GlassContainer(
                              borderRadius: 16,
                              padding: const EdgeInsets.all(28),
                              child: Center(
                                child: Column(
                                  children: [
                                    const Text(
                                      'No restaurants match in this city.',
                                      style: TextStyle(
                                        color: AppTheme.textSecondary,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    ElevatedButton.icon(
                                      onPressed: _showAddRestaurantDialog,
                                      icon: const Icon(Icons.restaurant),
                                      label: const Text('Add Restaurant'),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            ResponsiveGrid(
                              maxColumns: 3,
                              children: filteredRestaurants.map((restaurant) {
                                return GlassContainer(
                                  borderRadius: 14,
                                  padding: const EdgeInsets.all(14),
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            RestaurantDashboardScreen(
                                              restaurant: restaurant,
                                            ),
                                      ),
                                    ).then(
                                      (_) => _fetchData(isInitialLoad: false),
                                    );
                                  },
                                  child: Row(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: SizedBox(
                                          width: 54,
                                          height: 54,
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
                                                              .textSecondary,
                                                        ),
                                                      ),
                                                )
                                              : Container(
                                                  color:
                                                      AppTheme.surfaceElevated,
                                                  child: const Icon(
                                                    Icons.restaurant,
                                                    color:
                                                        AppTheme.textSecondary,
                                                  ),
                                                ),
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
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    restaurant.name,
                                                    style: const TextStyle(
                                                      color:
                                                          AppTheme.textPrimary,
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 6,
                                                        vertical: 2,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: restaurant.active
                                                        ? AppTheme.successBg
                                                        : AppTheme.errorBg,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          6,
                                                        ),
                                                  ),
                                                  child: Text(
                                                    restaurant.active
                                                        ? 'ACTIVE'
                                                        : 'INACTIVE',
                                                    style: TextStyle(
                                                      color: restaurant.active
                                                          ? AppTheme.successText
                                                          : AppTheme.errorText,
                                                      fontSize: 9,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 3),
                                            if (restaurant.address.isNotEmpty)
                                              Text(
                                                restaurant.address,
                                                style: const TextStyle(
                                                  color: AppTheme.textSecondary,
                                                  fontSize: 11,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                if (restaurant
                                                    .foodLicenseNumber
                                                    .isNotEmpty)
                                                  Expanded(
                                                    child: Text(
                                                      'FSSAI: ${restaurant.foodLicenseNumber}',
                                                      style: const TextStyle(
                                                        color: AppTheme
                                                            .textSecondary,
                                                        fontSize: 10,
                                                      ),
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 6,
                                                        vertical: 2,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: AppTheme.warningBg,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          4,
                                                        ),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      const Icon(
                                                        Icons.star,
                                                        size: 11,
                                                        color: AppTheme
                                                            .warningText,
                                                      ),
                                                      const SizedBox(width: 2),
                                                      Text(
                                                        '${restaurant.rating} (${restaurant.ratingCount})',
                                                        style: const TextStyle(
                                                          color: AppTheme
                                                              .warningText,
                                                          fontSize: 10,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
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
  }

  Widget _buildSidebar({required bool isDrawer}) {
    return Container(
      width: 248,
      decoration: const BoxDecoration(
        color: AppTheme.surfaceColor,
        border: Border(right: BorderSide(color: AppTheme.borderLight)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppTheme.borderLight)),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    gradient: const LinearGradient(
                      colors: [
                        AppTheme.primaryAccent,
                        AppTheme.secondaryAccent,
                      ],
                    ),
                  ),
                  child: const Icon(Icons.bolt, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PARINDEY',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                        ),
                      ),
                      Text(
                        'Master Admin Console',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              itemCount: _sections.length,
              itemBuilder: (ctx, idx) {
                final item = _sections[idx];
                final isSelected = _selectedIndex == idx;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        _selectSection(idx);
                        if (isDrawer) Navigator.pop(ctx);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? item.accent.withValues(alpha: 0.16)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? item.accent.withValues(alpha: 0.45)
                                : Colors.transparent,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              item.icon,
                              size: 18,
                              color: isSelected
                                  ? item.accent
                                  : AppTheme.textSecondary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                item.label,
                                style: TextStyle(
                                  color: isSelected
                                      ? AppTheme.textPrimary
                                      : AppTheme.textSecondary,
                                  fontSize: 13,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isSelected)
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: item.accent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppTheme.borderLight)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.successBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.cloud_done,
                        size: 12,
                        color: AppTheme.successText,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'RAILWAY LIVE',
                        style: TextStyle(
                          color: AppTheme.successText,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                const NotificationBellWidget(),
                IconButton(
                  onPressed: widget.onLogout,
                  tooltip: 'Sign out',
                  icon: const Icon(
                    Icons.logout,
                    color: AppTheme.textSecondary,
                    size: 18,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 1000;
    final activeTitle = _sections[_selectedIndex].label;

    if (isDesktop) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        body: Row(
          children: [
            _buildSidebar(isDrawer: false),
            Expanded(
              child: Column(
                children: [
                  if (_selectedIndex == 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 14,
                      ),
                      decoration: const BoxDecoration(
                        color: AppTheme.surfaceColor,
                        border: Border(
                          bottom: BorderSide(color: AppTheme.borderLight),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.dashboard_rounded,
                            color: AppTheme.primaryAccent,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'MASTER OVERVIEW & CITIES',
                                  style: TextStyle(
                                    color: AppTheme.textPrimary,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'Real-time revenue charts, network ratings & city restaurants',
                                  style: TextStyle(
                                    color: AppTheme.textSecondary,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: _showAddCityDialog,
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text(
                              '+ City',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.successText,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: _showAddRestaurantDialog,
                            icon: const Icon(Icons.restaurant, size: 16),
                            label: const Text(
                              '+ Restaurant',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            icon: const Icon(
                              Icons.refresh,
                              color: AppTheme.textPrimary,
                            ),
                            onPressed: () => _fetchData(isInitialLoad: false),
                            tooltip: 'Refresh Overview',
                          ),
                        ],
                      ),
                    ),
                  Expanded(child: _buildActiveWorkspace()),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      drawer: Drawer(
        backgroundColor: AppTheme.surfaceColor,
        child: SafeArea(child: _buildSidebar(isDrawer: true)),
      ),
      appBar: AppBar(
        title: Text(
          activeTitle.toUpperCase(),
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppTheme.surfaceColor,
        foregroundColor: AppTheme.textPrimary,
        actions: [
          const NotificationBellWidget(),
          IconButton(
            icon: const Icon(
              Icons.refresh,
              color: AppTheme.textPrimary,
              size: 20,
            ),
            onPressed: () => _fetchData(isInitialLoad: false),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _buildActiveWorkspace(),
    );
  }
}
