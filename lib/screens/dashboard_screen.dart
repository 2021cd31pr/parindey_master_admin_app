import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/admin_kpi_response.dart';
import '../providers/admin_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/add_city_dialog.dart';
import '../widgets/add_restaurant_dialog.dart';
import '../widgets/glass_container.dart';
import 'restaurant_dashboard_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final provider = Provider.of<AdminProvider>(context, listen: false);
    await provider.fetchCities();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('PARINDEY MASTER ADMIN'),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0.5,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.successBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.successText.withValues(alpha: 0.2)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.cloud_done, size: 12, color: AppTheme.successText),
                SizedBox(width: 4),
                Text(
                  'CLOUD LIVE',
                  style: TextStyle(
                    color: AppTheme.successText,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.textPrimary),
            onPressed: _loadData,
            tooltip: 'Refresh All Data',
          ),
        ],
      ),
      body: Consumer<AdminProvider>(
        builder: (context, adminProvider, child) {
          if (adminProvider.isLoading && adminProvider.cities.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppTheme.primaryAccent),
                  SizedBox(height: 16),
                  Text(
                    'Connecting to Live Render Backend...',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                ],
              ),
            );
          }

          final cities = adminProvider.cities;
          final kpis = adminProvider.kpiData;
          final restaurants = adminProvider.currentCityRestaurants;
          final selectedCityId = adminProvider.selectedCityId;
          final error = adminProvider.errorMessage;

          return RefreshIndicator(
            color: AppTheme.primaryAccent,
            backgroundColor: Colors.white,
            onRefresh: _loadData,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // SECTION 1: SALES KPI ROW (REAL BACKEND DATA ONLY)
                  const Text(
                    'Sales & Revenue Overview',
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
                      _buildMutedKpiCard(
                        emoji: '💰',
                        label: 'Daily Sales',
                        value: kpis != null ? '₹${kpis.dailySales.toStringAsFixed(0)}' : '₹0',
                        bgColor: const Color(0xFFEEF2FF),
                        textColor: const Color(0xFF4F46E5),
                      ),
                      _buildMutedKpiCard(
                        emoji: '📅',
                        label: 'Weekly Sales',
                        value: kpis != null ? '₹${kpis.weeklySales.toStringAsFixed(0)}' : '₹0',
                        bgColor: const Color(0xFFECFDF5),
                        textColor: const Color(0xFF059669),
                      ),
                      _buildMutedKpiCard(
                        emoji: '📈',
                        label: 'Monthly Sales',
                        value: kpis != null ? '₹${kpis.monthlySales.toStringAsFixed(0)}' : '₹0',
                        bgColor: const Color(0xFFFFFBEB),
                        textColor: const Color(0xFFD97706),
                      ),
                      _buildMutedKpiCard(
                        emoji: '💎',
                        label: 'Total Revenue',
                        value: kpis != null ? '₹${kpis.totalRevenue.toStringAsFixed(0)}' : '₹0',
                        bgColor: const Color(0xFFF5F3FF),
                        textColor: const Color(0xFF7C3AED),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // SECTION 2: OPERATIONS & QUALITY OVERVIEW ROW
                  const Text(
                    'Operations & Quality Summary',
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
                      _buildMutedKpiCard(
                        emoji: '🏙️',
                        label: 'Cities',
                        value: '${kpis?.totalCities ?? cities.length}',
                        bgColor: const Color(0xFFF1F5F9),
                        textColor: AppTheme.textPrimary,
                      ),
                      _buildMutedKpiCard(
                        emoji: '🍽️',
                        label: 'Restaurants',
                        value: kpis != null
                            ? '${kpis.activeRestaurants} / ${kpis.totalRestaurants}'
                            : '${restaurants.where((r) => r.active).length} Active',
                        bgColor: AppTheme.successBg,
                        textColor: AppTheme.successText,
                      ),
                      _buildMutedKpiCard(
                        emoji: '⭐',
                        label: 'Avg Rating',
                        value: kpis != null
                            ? '${kpis.averagePlatformRating.toStringAsFixed(1)}★ (${kpis.totalRatingsCount})'
                            : '0.0★ (0)',
                        bgColor: AppTheme.warningBg,
                        textColor: AppTheme.warningText,
                      ),
                      _buildMutedKpiCard(
                        emoji: '⚠️',
                        label: 'Open Complaints',
                        value: kpis != null ? '${kpis.openComplaintsCount} Alert' : '0 Alert',
                        bgColor: AppTheme.errorBg,
                        textColor: AppTheme.errorText,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  if (error != null)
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
                              'Backend Connection Issue:\n$error',
                              style: const TextStyle(color: AppTheme.errorText, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // SECTION 3: TOP DISHES HORIZONTAL LIST
                  const Text(
                    '🔥 Top Performing Dishes',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (kpis != null && kpis.topDishes.isNotEmpty)
                    SizedBox(
                      height: 110,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: kpis.topDishes.length,
                        itemBuilder: (ctx, idx) {
                          final dish = kpis.topDishes[idx];
                          return Container(
                            width: 200,
                            margin: const EdgeInsets.only(right: 10),
                            child: GlassContainer(
                              borderRadius: 12,
                              padding: const EdgeInsets.all(10),
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: SizedBox(
                                      width: 50,
                                      height: 50,
                                      child: dish.imageUrl.isNotEmpty
                                          ? Image.network(
                                              dish.imageUrl,
                                              fit: BoxFit.cover,
                                              errorBuilder: (c, e, s) => Container(
                                                color: Colors.grey.shade200,
                                                child: const Icon(Icons.fastfood, size: 20, color: AppTheme.textPrimary),
                                              ),
                                            )
                                          : Container(
                                              color: Colors.grey.shade200,
                                              child: const Icon(Icons.fastfood, size: 20, color: AppTheme.textPrimary),
                                            ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          dish.dishName,
                                          style: const TextStyle(
                                            color: AppTheme.textPrimary,
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          dish.restaurantName,
                                          style: const TextStyle(
                                            color: AppTheme.textSecondary,
                                            fontSize: 10,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: AppTheme.successBg,
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                '${dish.orderCount} orders',
                                                style: const TextStyle(color: AppTheme.successText, fontSize: 9, fontWeight: FontWeight.bold),
                                              ),
                                            ),
                                            Text(
                                              '₹${dish.price.toStringAsFixed(0)}',
                                              style: const TextStyle(color: AppTheme.textPrimary, fontSize: 11, fontWeight: FontWeight.bold),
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
                    )
                  else
                    GlassContainer(
                      borderRadius: 12,
                      padding: const EdgeInsets.all(12),
                      child: const Center(
                        child: Text(
                          'No top dishes reported yet in database.',
                          style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),

                  // SECTION 4: COMPLAINTS & REVIEWS TABS / CARDS
                  GlassContainer(
                    borderRadius: 12,
                    padding: const EdgeInsets.all(3),
                    child: TabBar(
                      controller: _tabController,
                      indicatorColor: AppTheme.primaryAccent,
                      labelColor: AppTheme.primaryAccent,
                      unselectedLabelColor: AppTheme.textSecondary,
                      indicatorSize: TabBarIndicatorSize.tab,
                      tabs: const [
                        Tab(text: '⚠️ Recent Complaints'),
                        Tab(text: '⭐ Customer Reviews'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 170,
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildComplaintsTab(kpis?.recentComplaints ?? []),
                        _buildReviewsTab(kpis?.recentReviews ?? []),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // SECTION 5: CITY SELECTOR DROPDOWN & ADD CITY BUTTON
                  GlassContainer(
                    borderRadius: 12,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      children: [
                        const Icon(Icons.location_city, color: AppTheme.primaryAccent, size: 18),
                        const SizedBox(width: 8),
                        const Text(
                          'City Filter:',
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
                                value: selectedCityId,
                                isExpanded: true,
                                hint: const Text('Select City', style: TextStyle(fontSize: 13)),
                                items: cities.map((city) {
                                  return DropdownMenuItem<String>(
                                    value: city.id,
                                    child: Text(
                                      city.state.isNotEmpty ? '${city.name}, ${city.state}' : city.name,
                                      style: const TextStyle(
                                        color: AppTheme.textPrimary,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  );
                                }).toList(),
                                onChanged: (newCityId) {
                                  adminProvider.setSelectedCityId(newCityId);
                                },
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
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (ctx) => const AddCityDialog(),
                            );
                          },
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('+ City', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // SECTION 6: RESTAURANTS CARDS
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
                      if (selectedCityId != null)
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
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (ctx) => AddRestaurantDialog(cityId: selectedCityId),
                            );
                          },
                          icon: const Icon(Icons.restaurant, size: 14),
                          label: const Text(
                            '+ Add Restaurant',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  if (restaurants.isEmpty && error == null)
                    const SizedBox(
                      height: 150,
                      child: Center(
                        child: Text(
                          'No restaurants found in database for this city.\nTap + Add Restaurant to onboard one.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                        ),
                      ),
                    ),

                  if (restaurants.isNotEmpty)
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: restaurants.length,
                      itemBuilder: (context, index) {
                        final restaurant = restaurants[index];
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
                                    width: 54,
                                    height: 54,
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
                                              border: Border.all(
                                                color: restaurant.active ? AppTheme.successText.withValues(alpha: 0.3) : AppTheme.errorText.withValues(alpha: 0.3),
                                              ),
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
          );
        },
      ),
    );
  }

  Widget _buildMutedKpiCard({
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

  Widget _buildComplaintsTab(List<CustomerComplaintKpi> complaints) {
    if (complaints.isEmpty) {
      return GlassContainer(
        borderRadius: 12,
        padding: const EdgeInsets.all(12),
        child: const Center(
          child: Text('No active complaints in database.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
        ),
      );
    }
    return GlassContainer(
      borderRadius: 12,
      child: ListView.separated(
        shrinkWrap: true,
        itemCount: complaints.length,
        separatorBuilder: (c, i) => const Divider(color: AppTheme.borderLight, height: 1),
        itemBuilder: (ctx, idx) {
          final complaint = complaints[idx];
          final isOpen = complaint.status == 'OPEN';
          return ListTile(
            dense: true,
            leading: CircleAvatar(
              backgroundColor: isOpen ? AppTheme.errorBg : AppTheme.successBg,
              radius: 14,
              child: Icon(
                isOpen ? Icons.warning_amber : Icons.check_circle_outline,
                size: 14,
                color: isOpen ? AppTheme.errorText : AppTheme.successText,
              ),
            ),
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${complaint.customerName} (${complaint.restaurantName})',
                  style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12, fontWeight: FontWeight.bold),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: isOpen ? AppTheme.errorBg : AppTheme.successBg,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    complaint.status,
                    style: TextStyle(
                      color: isOpen ? AppTheme.errorText : AppTheme.successText,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            subtitle: Text(
              '${complaint.issueType}: ${complaint.description}',
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          );
        },
      ),
    );
  }

  Widget _buildReviewsTab(List<CustomerReviewKpi> reviews) {
    if (reviews.isEmpty) {
      return GlassContainer(
        borderRadius: 12,
        padding: const EdgeInsets.all(12),
        child: const Center(
          child: Text('No customer reviews recorded in database.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
        ),
      );
    }
    return GlassContainer(
      borderRadius: 12,
      child: ListView.separated(
        shrinkWrap: true,
        itemCount: reviews.length,
        separatorBuilder: (c, i) => const Divider(color: AppTheme.borderLight, height: 1),
        itemBuilder: (ctx, idx) {
          final review = reviews[idx];
          return ListTile(
            dense: true,
            leading: const CircleAvatar(
              backgroundColor: AppTheme.warningBg,
              radius: 14,
              child: Icon(Icons.star, size: 14, color: AppTheme.warningText),
            ),
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${review.reviewerName} • ${review.restaurantName}',
                  style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12, fontWeight: FontWeight.bold),
                ),
                Text(
                  '${review.rating} ★',
                  style: const TextStyle(color: AppTheme.warningText, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            subtitle: Text(
              review.feedback,
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          );
        },
      ),
    );
  }
}
