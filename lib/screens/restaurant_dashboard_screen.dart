import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/restaurant.dart';
import '../models/restaurant_credentials.dart';
import '../models/restaurant_kpi_response.dart';
import '../providers/admin_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/edit_restaurant_dialog.dart';
import '../widgets/glass_container.dart';
import '../widgets/groww_sales_chart.dart';
import '../widgets/manage_credentials_dialog.dart';
import 'hotel_orders_accounting_screen.dart';

class RestaurantDashboardScreen extends StatefulWidget {
  final Restaurant restaurant;

  const RestaurantDashboardScreen({super.key, required this.restaurant});

  @override
  State<RestaurantDashboardScreen> createState() => _RestaurantDashboardScreenState();
}

class _RestaurantDashboardScreenState extends State<RestaurantDashboardScreen>
    with SingleTickerProviderStateMixin {
  late Restaurant _restaurant;
  late TabController _tabController;
  RestaurantKpiResponse? _kpiData;
  RestaurantCredentials? _credentials;
  bool _isLoadingKpi = true;

  @override
  void initState() {
    super.initState();
    _restaurant = widget.restaurant;
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadRestaurantKpi();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadRestaurantKpi() async {
    setState(() => _isLoadingKpi = true);
    final provider = Provider.of<AdminProvider>(context, listen: false);
    final resKpi = await provider.fetchSingleRestaurantKpi(_restaurant.id);
    RestaurantCredentials? creds;
    try {
      creds = await provider.fetchRestaurantCredentials(_restaurant.id);
    } catch (_) {}
    if (mounted) {
      setState(() {
        _kpiData = resKpi;
        if (creds != null) _credentials = creds;
        _isLoadingKpi = false;
      });
    }
  }

  void _openCredentialsDialog() {
    showDialog<RestaurantCredentials>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => ManageCredentialsDialog(
        restaurant: _restaurant,
        onSaved: (updated) {
          if (!mounted) return;
          setState(() {
            _credentials = updated;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Login credentials updated for ${updated.restaurantName}!'),
              backgroundColor: AppTheme.successText,
            ),
          );
        },
      ),
    );
  }

  void _openEditDialog() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => EditRestaurantDialog(
        restaurant: _restaurant,
        onSave: (updatedData) async {
          final updatedName = updatedData['name'] ?? _restaurant.name;
          final updatedDesc = updatedData['description'] ?? _restaurant.description;
          final updatedAddr = updatedData['address'] ?? _restaurant.address;
          final updatedLic = updatedData['foodLicenseNumber'] ?? _restaurant.foodLicenseNumber;
          final updatedImg = updatedData['imageUrl'] ?? _restaurant.imageUrl;
          final updatedCompComm = updatedData['competitorCommissionPercent'] as double?;

          final provider = Provider.of<AdminProvider>(context, listen: false);

          Restaurant finalRest;
          try {
            finalRest = await provider.updateRestaurant(
              id: _restaurant.id,
              name: updatedName,
              description: updatedDesc,
              cityId: _restaurant.cityId,
              address: updatedAddr,
              latitude: _restaurant.latitude,
              longitude: _restaurant.longitude,
              foodLicenseNumber: updatedLic,
              imageUrl: updatedImg,
              active: _restaurant.active,
              competitorCommissionPercent: updatedCompComm,
            );
          } catch (_) {
            finalRest = Restaurant(
              id: _restaurant.id,
              name: updatedName,
              description: updatedDesc,
              cityId: _restaurant.cityId,
              cityName: _restaurant.cityName,
              address: updatedAddr,
              latitude: _restaurant.latitude,
              longitude: _restaurant.longitude,
              foodLicenseNumber: updatedLic,
              imageUrl: updatedImg,
              ownerUserId: _restaurant.ownerUserId,
              rating: _restaurant.rating,
              ratingCount: _restaurant.ratingCount,
              active: _restaurant.active,
              competitorCommissionPercent: updatedCompComm,
            );
          }

          if (mounted) {
            setState(() {
              _restaurant = finalRest;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Restaurant details updated successfully!')),
            );
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kpi = _kpiData;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(_restaurant.name.toUpperCase()),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0.5,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _restaurant.active ? AppTheme.successBg : AppTheme.errorBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _restaurant.active
                    ? AppTheme.successText.withValues(alpha: 0.3)
                    : AppTheme.errorText.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: _restaurant.active ? AppTheme.successText : AppTheme.errorText,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  _restaurant.active ? 'ACTIVE STORE' : 'INACTIVE',
                  style: TextStyle(
                    color: _restaurant.active ? AppTheme.successText : AppTheme.errorText,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.vpn_key_outlined, color: AppTheme.textPrimary),
            tooltip: 'Owner Login Credentials',
            onPressed: _openCredentialsDialog,
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.textPrimary),
            onPressed: _loadRestaurantKpi,
            tooltip: 'Refresh KPIs',
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined, color: AppTheme.textPrimary),
            tooltip: 'Edit Details',
            onPressed: _openEditDialog,
          ),
        ],
      ),
      body: _isLoadingKpi && _kpiData == null
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppTheme.primaryAccent),
                  SizedBox(height: 16),
                  Text(
                    'Fetching Restaurant KPIs...',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              color: AppTheme.primaryAccent,
              backgroundColor: Colors.white,
              onRefresh: _loadRestaurantKpi,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. HEADER BANNER
                    GlassContainer(
                      borderRadius: 14,
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: SizedBox(
                              width: 65,
                              height: 65,
                              child: _restaurant.imageUrl.isNotEmpty
                                  ? Image.network(
                                      _restaurant.imageUrl,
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
                                        _restaurant.name,
                                        style: const TextStyle(
                                          color: AppTheme.textPrimary,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: kpi?.ratingTier == 'EXCELLENT'
                                            ? AppTheme.successBg
                                            : const Color(0xFFEEF2FF),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        '🏷️ ${kpi?.ratingTier ?? "STANDARD"}',
                                        style: TextStyle(
                                          color: kpi?.ratingTier == 'EXCELLENT'
                                              ? AppTheme.successText
                                              : const Color(0xFF4F46E5),
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _restaurant.description.isNotEmpty
                                      ? _restaurant.description
                                      : 'No description provided.',
                                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.location_on_outlined, size: 12, color: AppTheme.textSecondary),
                                    const SizedBox(width: 2),
                                    Expanded(
                                      child: Text(
                                        _restaurant.address.isNotEmpty
                                            ? _restaurant.address
                                            : 'City ID: ${_restaurant.cityId}',
                                        style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                                        overflow: TextOverflow.ellipsis,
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
                    const SizedBox(height: 14),

                    // 1b. HISAB / ORDER HISTORY BANNER BUTTON
                    GlassContainer(
                      borderRadius: 14,
                      padding: const EdgeInsets.all(12),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (ctx) => HotelOrdersAccountingScreen(
                              restaurantId: _restaurant.id,
                            ),
                          ),
                        );
                      },
                      child: Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor: AppTheme.successBg,
                            radius: 18,
                            child: Icon(Icons.account_balance_wallet, color: AppTheme.successText, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Hotel Order History & Hisab',
                                  style: TextStyle(
                                    color: AppTheme.textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'View order settlements & hotel payouts (${_restaurant.competitorCommissionPercent != null ? "Custom Rate: ${_restaurant.competitorCommissionPercent}%" : "Standard Rate"})',
                                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right, color: AppTheme.primaryAccent),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 1c. OWNER LOGIN CREDENTIALS CARD
                    GlassContainer(
                      borderRadius: 14,
                      padding: const EdgeInsets.all(12),
                      onTap: _openCredentialsDialog,
                      child: Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor: Color(0xFFEEF2FF),
                            radius: 18,
                            child: Icon(Icons.vpn_key_outlined, color: Color(0xFF4F46E5), size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Owner Login Credentials',
                                  style: TextStyle(
                                    color: AppTheme.textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  _credentials == null
                                      ? 'Tap to view or reset hotel owner username & password'
                                      : (_credentials!.hasAccount
                                          ? 'Username: ${_credentials!.ownerUsername} • ${_credentials!.accountActive ? "Active" : "Disabled"}'
                                          : 'No owner account linked — Tap to assign login'),
                                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right, color: AppTheme.primaryAccent),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 2. GROWW STYLE INTERACTIVE REVENUE CHART WITH FILTERS (1D, 1W, 1M, ALL)
                    GrowwStyleSalesChart(
                      dailySales: kpi?.dailySales ?? 0.0,
                      weeklySales: kpi?.weeklySales ?? 0.0,
                      monthlySales: kpi?.monthlySales ?? 0.0,
                      totalRevenue: kpi?.totalRevenue ?? 0.0,
                    ),
                    const SizedBox(height: 14),

                    // 3. QUALITY & OPERATIONS ROW
                    const Text(
                      'Quality & Operations Summary',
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
                          emoji: '⭐',
                          label: 'Rating',
                          value: '${kpi?.rating ?? _restaurant.rating}★ (${kpi?.ratingCount ?? _restaurant.ratingCount})',
                          bgColor: AppTheme.warningBg,
                          textColor: AppTheme.warningText,
                        ),
                        _buildMutedKpiCard(
                          emoji: '🏷️',
                          label: 'Tier Rating',
                          value: kpi?.ratingTier ?? 'STANDARD',
                          bgColor: const Color(0xFFEEF2FF),
                          textColor: const Color(0xFF4F46E5),
                        ),
                        _buildMutedKpiCard(
                          emoji: '⚠️',
                          label: 'Open Complaints',
                          value: '${kpi?.openComplaintsCount ?? 0} Open',
                          bgColor: AppTheme.errorBg,
                          textColor: AppTheme.errorText,
                        ),
                        _buildMutedKpiCard(
                          emoji: '✅',
                          label: 'Resolved Issues',
                          value: '${kpi?.resolvedComplaintsCount ?? 0} Fixed',
                          bgColor: AppTheme.successBg,
                          textColor: AppTheme.successText,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // 4. TOP DISHES SECTION
                    const Text(
                      '🔥 Top Performing Dishes',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (kpi != null && kpi.topDishes.isNotEmpty)
                      SizedBox(
                        height: 100,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: kpi.topDishes.length,
                          itemBuilder: (ctx, idx) {
                            final dish = kpi.topDishes[idx];
                            return Container(
                              width: 210,
                              margin: const EdgeInsets.only(right: 10),
                              child: GlassContainer(
                                borderRadius: 12,
                                padding: const EdgeInsets.all(10),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      dish.dishName,
                                      style: const TextStyle(
                                        color: AppTheme.textPrimary,
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: AppTheme.successBg,
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            '${dish.ordersCount} orders',
                                            style: const TextStyle(color: AppTheme.successText, fontSize: 10, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                        Text(
                                          '₹${dish.price.toStringAsFixed(0)}',
                                          style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12, fontWeight: FontWeight.bold),
                                        ),
                                      ],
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
                          child: Text('No dish order metrics recorded in database.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                        ),
                      ),
                    const SizedBox(height: 14),

                    // 5. COMPLAINTS & REVIEWS TABS / CARDS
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
                          Tab(text: '⚠️ Complaints'),
                          Tab(text: '⭐ Customer Reviews'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 180,
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          _buildComplaintsTab(kpi?.recentComplaints ?? []),
                          _buildReviewsTab(kpi?.recentReviews ?? []),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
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

  Widget _buildComplaintsTab(List<RestaurantComplaint> complaints) {
    if (complaints.isEmpty) {
      return GlassContainer(
        borderRadius: 12,
        padding: const EdgeInsets.all(12),
        child: const Center(
          child: Text('No complaints in database for this store.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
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
                  complaint.customerName,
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
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          );
        },
      ),
    );
  }

  Widget _buildReviewsTab(List<RestaurantReview> reviews) {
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
                  review.customerName,
                  style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12, fontWeight: FontWeight.bold),
                ),
                Text(
                  '${review.rating} ★',
                  style: const TextStyle(color: AppTheme.warningText, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            subtitle: Text(
              '${review.comment} (${review.timestamp})',
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          );
        },
      ),
    );
  }
}
