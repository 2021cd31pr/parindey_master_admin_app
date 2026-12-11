import 'package:flutter/material.dart';
import '../models/admin_kpi_response.dart';
import '../models/city.dart';
import '../models/restaurant.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/add_city_dialog.dart';
import '../widgets/add_restaurant_dialog.dart';
import '../widgets/glass_container.dart';
import '../widgets/notification_bell_widget.dart';
import 'accounting_summary_screen.dart';
import 'admin_order_dispatch_screen.dart';
import 'delivery_partners_screen.dart';
import 'pricing_config_screen.dart';
import 'restaurant_applications_screen.dart';
import 'restaurant_dashboard_screen.dart';
import 'rider_hisab_screen.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final ApiService _apiService = ApiService();

  List<City> _cities = [];
  List<Restaurant> _restaurants = [];
  AdminKpiResponse? _kpis;
  String? _selectedCityId;

  bool _isLoading = true;
  String? _errorMessage;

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
        if (nextCityId == null || !citiesResult.any((c) => c.id == nextCityId)) {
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
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _onCityChanged(String? newCityId) async {
    if (newCityId == null || newCityId == _selectedCityId) return;

    setState(() {
      _selectedCityId = newCityId;
    });

    try {
      final fetchedRestaurants = await _apiService.fetchRestaurants(newCityId);
      if (mounted) {
        setState(() {
          _restaurants = fetchedRestaurants;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('PARINDEY ADMIN', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0.5,
        actions: [
          const NotificationBellWidget(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: AppTheme.successBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.successText.withValues(alpha: 0.2)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.cloud_done, size: 10, color: AppTheme.successText),
                SizedBox(width: 3),
                Text(
                  'LIVE',
                  style: TextStyle(
                    color: AppTheme.successText,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.textPrimary, size: 18),
            onPressed: () => _fetchData(isInitialLoad: false),
            tooltip: 'Refresh Real Data',
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: AppTheme.textPrimary, size: 20),
            tooltip: 'Admin Navigation Menu',
            onSelected: (value) {
              if (value == 'hisab') {
                Navigator.push(context, MaterialPageRoute(builder: (ctx) => const AccountingSummaryScreen()));
              } else if (value == 'rider_hisab') {
                Navigator.push(context, MaterialPageRoute(builder: (ctx) => const RiderHisabScreen()));
              } else if (value == 'pricing') {
                Navigator.push(context, MaterialPageRoute(builder: (ctx) => const PricingConfigScreen()));
              } else if (value == 'riders') {
                Navigator.push(context, MaterialPageRoute(builder: (ctx) => const DeliveryPartnersScreen()));
              } else if (value == 'dispatch') {
                Navigator.push(context, MaterialPageRoute(builder: (ctx) => const AdminOrderDispatchScreen()));
              } else if (value == 'shops') {
                Navigator.push(context, MaterialPageRoute(builder: (ctx) => const RestaurantApplicationsScreen()));
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'hisab', child: Row(children: [Icon(Icons.account_balance_wallet, size: 18, color: AppTheme.primaryAccent), SizedBox(width: 8), Text('Hotel Hisab')])),
              PopupMenuItem(value: 'rider_hisab', child: Row(children: [Icon(Icons.payments, size: 18, color: AppTheme.successText), SizedBox(width: 8), Text('Rider Hisab & Payouts')])),
              PopupMenuItem(value: 'pricing', child: Row(children: [Icon(Icons.settings_suggest, size: 18, color: AppTheme.primaryAccent), SizedBox(width: 8), Text('Pricing Config')])),
              PopupMenuItem(value: 'riders', child: Row(children: [Icon(Icons.two_wheeler, size: 18, color: AppTheme.primaryAccent), SizedBox(width: 8), Text('Delivery Partners')])),
              PopupMenuItem(value: 'dispatch', child: Row(children: [Icon(Icons.delivery_dining, size: 18, color: AppTheme.primaryAccent), SizedBox(width: 8), Text('Order Dispatch')])),
              PopupMenuItem(value: 'shops', child: Row(children: [Icon(Icons.storefront, size: 18, color: AppTheme.primaryAccent), SizedBox(width: 8), Text('Shop Approvals')])),
            ],
          ),
        ],
      ),
      body: _isLoading && _cities.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppTheme.primaryAccent),
                  SizedBox(height: 16),
                  Text(
                    'Loading real data from Railway backend...',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              color: AppTheme.primaryAccent,
              backgroundColor: Colors.white,
              onRefresh: () => _fetchData(isInitialLoad: false),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_errorMessage != null)
                      GlassContainer(
                        borderRadius: 12,
                        color: AppTheme.errorBg,
                        borderColor: AppTheme.errorText.withValues(alpha: 0.3),
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline, color: AppTheme.errorText),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Backend Issue: $_errorMessage',
                                style: const TextStyle(color: AppTheme.errorText, fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // 1. REAL KPI METRIC CARDS FROM BACKEND
                    const Text(
                      'Sales & Operations Overview',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      childAspectRatio: 2.3,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      children: [
                        _buildKpiCard(
                          emoji: '💰',
                          label: 'Daily Sales',
                          value: '₹${_kpis?.dailySales.toStringAsFixed(0) ?? "0"}',
                          bgColor: const Color(0xFFEEF2FF),
                          textColor: const Color(0xFF4F46E5),
                        ),
                        _buildKpiCard(
                          emoji: '📅',
                          label: 'Weekly Sales',
                          value: '₹${_kpis?.weeklySales.toStringAsFixed(0) ?? "0"}',
                          bgColor: AppTheme.successBg,
                          textColor: AppTheme.successText,
                        ),
                        _buildKpiCard(
                          emoji: '🏙️',
                          label: 'Cities',
                          value: '${_kpis?.totalCities ?? _cities.length}',
                          bgColor: const Color(0xFFF1F5F9),
                          textColor: AppTheme.textPrimary,
                        ),
                        _buildKpiCard(
                          emoji: '🍽️',
                          label: 'Restaurants',
                          value: _kpis != null
                              ? '${_kpis!.activeRestaurants} / ${_kpis!.totalRestaurants}'
                              : '${_restaurants.length} Total',
                          bgColor: AppTheme.warningBg,
                          textColor: AppTheme.warningText,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // 2. QUICK MANAGEMENT ACTIONS
                    const Text(
                      'Management Actions',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: GlassContainer(
                            borderRadius: 12,
                            padding: const EdgeInsets.all(10),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (ctx) => const AccountingSummaryScreen()),
                              );
                            },
                            child: const Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: AppTheme.successBg,
                                  radius: 16,
                                  child: Icon(Icons.account_balance_wallet, color: AppTheme.successText, size: 18),
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Hisab / Accounting',
                                        style: TextStyle(
                                          color: AppTheme.textPrimary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        'Hotel Payouts & Profit',
                                        style: TextStyle(color: AppTheme.textSecondary, fontSize: 9),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: GlassContainer(
                            borderRadius: 12,
                            padding: const EdgeInsets.all(10),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (ctx) => const PricingConfigScreen()),
                              );
                            },
                            child: const Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: Color(0xFFEEF2FF),
                                  radius: 16,
                                  child: Icon(Icons.settings_suggest, color: Color(0xFF4F46E5), size: 18),
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Pricing Config',
                                        style: TextStyle(
                                          color: AppTheme.textPrimary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        'Coupons & Slabs',
                                        style: TextStyle(color: AppTheme.textSecondary, fontSize: 9),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: GlassContainer(
                            borderRadius: 12,
                            padding: const EdgeInsets.all(10),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (ctx) => const AdminOrderDispatchScreen()),
                              );
                            },
                            child: const Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: AppTheme.warningBg,
                                  radius: 16,
                                  child: Icon(Icons.delivery_dining, color: AppTheme.warningText, size: 18),
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Dispatch',
                                        style: TextStyle(
                                          color: AppTheme.textPrimary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        'Assign Orders',
                                        style: TextStyle(color: AppTheme.textSecondary, fontSize: 9),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // 3. CITY SELECTOR & ADD CITY BUTTON
                    GlassContainer(
                      borderRadius: 12,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(
                        children: [
                          const Icon(Icons.location_city, color: AppTheme.primaryAccent, size: 18),
                          const SizedBox(width: 8),
                          const Text(
                            'City:',
                            style: TextStyle(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppTheme.borderLight),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _selectedCityId,
                                  isExpanded: true,
                                  hint: const Text('Select City', style: TextStyle(fontSize: 13)),
                                  items: _cities.map((city) {
                                    return DropdownMenuItem<String>(
                                      value: city.id,
                                      child: Text(
                                        city.name,
                                        style: const TextStyle(
                                          color: AppTheme.textPrimary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: _onCityChanged,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryAccent,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: _showAddCityDialog,
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text('+ City', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 4. RESTAURANTS SECTION WITH EMPTY STATE
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Restaurants',
                          style: TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppTheme.primaryAccent,
                            elevation: 0,
                            side: const BorderSide(color: AppTheme.borderLight),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: _showAddRestaurantDialog,
                          icon: const Icon(Icons.restaurant, size: 14),
                          label: const Text(
                            '+ Add Restaurant',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    if (_cities.isEmpty)
                      SizedBox(
                        height: 180,
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                "No cities added yet. Click '+ Add City' to create your first city.",
                                textAlign: TextAlign.center,
                                style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.primaryAccent,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: _showAddCityDialog,
                                icon: const Icon(Icons.add),
                                label: const Text('Create First City'),
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (_restaurants.isEmpty)
                      SizedBox(
                        height: 180,
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                "No restaurants in this city. Click '+ Add Restaurant' to create one.",
                                textAlign: TextAlign.center,
                                style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.primaryAccent,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: _showAddRestaurantDialog,
                                icon: const Icon(Icons.restaurant),
                                label: const Text('Add Restaurant'),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _restaurants.length,
                        itemBuilder: (context, index) {
                          final restaurant = _restaurants[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: GlassContainer(
                              borderRadius: 12,
                              padding: const EdgeInsets.all(12),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => RestaurantDashboardScreen(
                                      restaurant: restaurant,
                                    ),
                                  ),
                                );
                              },
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: SizedBox(
                                      width: 52,
                                      height: 52,
                                      child: restaurant.imageUrl.isNotEmpty
                                          ? Image.network(
                                              restaurant.imageUrl,
                                              fit: BoxFit.cover,
                                              errorBuilder: (ctx, e, st) => Container(
                                                color: const Color(0xFFF1F5F9),
                                                child: const Icon(Icons.restaurant, color: AppTheme.textPrimary),
                                              ),
                                            )
                                          : Container(
                                              color: const Color(0xFFF1F5F9),
                                              child: const Icon(Icons.restaurant, color: AppTheme.textPrimary),
                                            ),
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
                                              child: Text(
                                                restaurant.name,
                                                style: const TextStyle(
                                                  color: AppTheme.textPrimary,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: restaurant.active ? AppTheme.successBg : AppTheme.errorBg,
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                restaurant.active ? 'ACTIVE' : 'INACTIVE',
                                                style: TextStyle(
                                                  color: restaurant.active ? AppTheme.successText : AppTheme.errorText,
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        if (restaurant.address.isNotEmpty)
                                          Text(
                                            restaurant.address,
                                            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        const SizedBox(height: 2),
                                        Row(
                                          children: [
                                            if (restaurant.foodLicenseNumber.isNotEmpty)
                                              Expanded(
                                                child: Text(
                                                  'FSSAI: ${restaurant.foodLicenseNumber}',
                                                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                              decoration: BoxDecoration(
                                                color: AppTheme.warningBg,
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(Icons.star, size: 11, color: AppTheme.warningText),
                                                  const SizedBox(width: 2),
                                                  Text(
                                                    '${restaurant.rating} (${restaurant.ratingCount})',
                                                    style: const TextStyle(color: AppTheme.warningText, fontSize: 10, fontWeight: FontWeight.bold),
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

  Widget _buildKpiCard({
    required String emoji,
    required String label,
    required String value,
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
                  style: TextStyle(
                    color: textColor,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  label,
                  style: TextStyle(
                    color: textColor.withValues(alpha: 0.8),
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
