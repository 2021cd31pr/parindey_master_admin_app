import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/restaurant.dart';
import '../models/restaurant_credentials.dart';
import '../models/restaurant_kpi_response.dart';
import '../providers/admin_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_kpi_graphs.dart';
import '../widgets/dark_loading_widgets.dart';
import '../widgets/edit_restaurant_dialog.dart';
import '../widgets/glass_container.dart';
import '../widgets/groww_sales_chart.dart';
import '../widgets/manage_credentials_dialog.dart';
import '../widgets/web_responsive_layout.dart';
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
  bool _isRefreshing = false;
  bool _isMutating = false;
  int _animSeed = 0;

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
    if (_kpiData == null) {
      setState(() => _isLoadingKpi = true);
    } else {
      setState(() => _isRefreshing = true);
    }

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
        _isRefreshing = false;
        _animSeed++;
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
          setState(() => _credentials = updated);
          _loadRestaurantKpi();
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
          setState(() => _isMutating = true);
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
              _isMutating = false;
            });
            await _loadRestaurantKpi();
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Restaurant details updated & KPIs refreshed!'), backgroundColor: AppTheme.successText),
              );
            }
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kpi = _kpiData;
    final ratingVal = kpi?.rating ?? _restaurant.rating;
    final ratingCnt = kpi?.ratingCount ?? _restaurant.ratingCount;
    final openComp = kpi?.openComplaintsCount ?? 0;
    final resolvedComp = kpi?.resolvedComplaintsCount ?? 0;
    final isWide = MediaQuery.sizeOf(context).width >= 940;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(_restaurant.name.toUpperCase()),
        backgroundColor: AppTheme.surfaceColor,
        foregroundColor: AppTheme.textPrimary,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8, top: 12, bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _restaurant.active ? AppTheme.successBg : AppTheme.errorBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: (_restaurant.active ? AppTheme.successText : AppTheme.errorText).withValues(alpha: 0.4),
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
                  _restaurant.active ? 'ACTIVE' : 'INACTIVE',
                  style: TextStyle(
                    color: _restaurant.active ? AppTheme.successText : AppTheme.errorText,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          IconButton(icon: const Icon(Icons.vpn_key_outlined), tooltip: 'Owner Login Credentials', onPressed: _openCredentialsDialog),
          IconButton(icon: const Icon(Icons.refresh), tooltip: 'Refresh KPIs', onPressed: _loadRestaurantKpi),
          IconButton(icon: const Icon(Icons.edit_outlined), tooltip: 'Edit Details', onPressed: _openEditDialog),
        ],
      ),
      body: MutationLoadingOverlay(
        isLoading: _isMutating,
        message: 'Saving restaurant updates & refreshing KPIs...',
        child: Column(
          children: [
            TopSyncProgressBar(active: _isRefreshing, label: 'Syncing restaurant telemetry...'),
            Expanded(
              child: _isLoadingKpi && _kpiData == null
                  ? const DarkPulseLoader(
                      message: 'Fetching Restaurant KPIs & Revenue Charts...',
                      subMessage: 'Loading top dishes, reviews & settlement status',
                    )
                  : RefreshIndicator(
                      color: AppTheme.secondaryAccent,
                      backgroundColor: AppTheme.surfaceColor,
                      onRefresh: _loadRestaurantKpi,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: WebPageBody(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // TOP SPLIT: LEFT (Restaurant Profile + Actions) | RIGHT (Groww Revenue Trajectory)
                              ResponsiveSplitRow(
                                breakpoint: 920,
                                leftFlex: 5,
                                rightFlex: 7,
                                left: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    GlassContainer(
                                      borderRadius: 16,
                                      padding: const EdgeInsets.all(14),
                                      child: Row(
                                        children: [
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(12),
                                            child: SizedBox(
                                              width: 70,
                                              height: 70,
                                              child: _restaurant.imageUrl.isNotEmpty
                                                  ? Image.network(
                                                      _restaurant.imageUrl,
                                                      fit: BoxFit.cover,
                                                      errorBuilder: (_, _, _) => Container(
                                                        color: AppTheme.surfaceElevated,
                                                        child: const Icon(Icons.restaurant, color: AppTheme.textSecondary),
                                                      ),
                                                    )
                                                  : Container(
                                                      color: AppTheme.surfaceElevated,
                                                      child: const Icon(Icons.restaurant, color: AppTheme.textSecondary),
                                                    ),
                                            ),
                                          ),
                                          const SizedBox(width: 14),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        _restaurant.name,
                                                        style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold),
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                    ),
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                      decoration: BoxDecoration(
                                                        color: kpi?.ratingTier == 'EXCELLENT' ? AppTheme.successBg : AppTheme.infoBg,
                                                        borderRadius: BorderRadius.circular(6),
                                                      ),
                                                      child: Text(
                                                        kpi?.ratingTier ?? 'STANDARD',
                                                        style: TextStyle(
                                                          color: kpi?.ratingTier == 'EXCELLENT' ? AppTheme.successText : AppTheme.infoText,
                                                          fontSize: 9,
                                                          fontWeight: FontWeight.bold,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  _restaurant.description.isNotEmpty ? _restaurant.description : 'No description provided.',
                                                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                                                  maxLines: 2,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                                const SizedBox(height: 4),
                                                Row(
                                                  children: [
                                                    const Icon(Icons.location_on_outlined, size: 13, color: AppTheme.secondaryAccent),
                                                    const SizedBox(width: 4),
                                                    Expanded(
                                                      child: Text(
                                                        _restaurant.address.isNotEmpty ? _restaurant.address : 'City ID: ${_restaurant.cityId}',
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
                                    const SizedBox(height: 12),
                                    GlassContainer(
                                      borderRadius: 14,
                                      padding: const EdgeInsets.all(14),
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (ctx) => HotelOrdersAccountingScreen(restaurantId: _restaurant.id),
                                          ),
                                        ).then((_) => _loadRestaurantKpi());
                                      },
                                      child: Row(
                                        children: [
                                          const CircleAvatar(
                                            backgroundColor: AppTheme.successBg,
                                            radius: 19,
                                            child: Icon(Icons.account_balance_wallet, color: AppTheme.successText, size: 20),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                const Text('Hotel Order History & Hisab', style: TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.bold)),
                                                Text(
                                                  'View settlements & payouts (${_restaurant.competitorCommissionPercent != null ? "Custom: ${_restaurant.competitorCommissionPercent}%" : "Standard Rate"})',
                                                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const Icon(Icons.chevron_right, color: AppTheme.secondaryAccent),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    GlassContainer(
                                      borderRadius: 14,
                                      padding: const EdgeInsets.all(14),
                                      onTap: _openCredentialsDialog,
                                      child: Row(
                                        children: [
                                          const CircleAvatar(
                                            backgroundColor: AppTheme.infoBg,
                                            radius: 19,
                                            child: Icon(Icons.vpn_key_outlined, color: AppTheme.infoText, size: 20),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                const Text('Owner Login Credentials', style: TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.bold)),
                                                Text(
                                                  _credentials == null
                                                      ? 'Tap to view or reset hotel owner login'
                                                      : (_credentials!.hasAccount
                                                          ? 'Username: ${_credentials!.ownerUsername} \u2022 ${_credentials!.accountActive ? "Active" : "Disabled"}'
                                                          : 'No owner account linked - Tap to assign'),
                                                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ],
                                            ),
                                          ),
                                          const Icon(Icons.chevron_right, color: AppTheme.secondaryAccent),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                right: GrowwStyleSalesChart(
                                  dailySales: kpi?.dailySales ?? 0.0,
                                  weeklySales: kpi?.weeklySales ?? 0.0,
                                  monthlySales: kpi?.monthlySales ?? 0.0,
                                  totalRevenue: kpi?.totalRevenue ?? 0.0,
                                ),
                              ),
                              const SizedBox(height: 16),

                              // ANIMATED QUALITY, COMPLAINTS & TOP DISHES GRAPHS (NO KPI CARDS)
                              ResponsiveSplitRow(
                                breakpoint: 920,
                                left: AnimatedDonutKpiGraph(
                                  title: 'Quality & Issue Resolution Graph',
                                  subtitle: '$ratingCnt customer ratings \u2022 Tier: ${kpi?.ratingTier ?? "STANDARD"}',
                                  animationSeed: _animSeed,
                                  centerTitle: 'Avg Rating',
                                  centerValue: '${ratingVal.toStringAsFixed(1)} \u2605',
                                  segments: [
                                    DonutSegment(label: 'Resolved Issues', value: resolvedComp.toDouble(), displayValue: '$resolvedComp', color: AppTheme.successText),
                                    DonutSegment(label: 'Open Complaints', value: openComp.toDouble(), displayValue: '$openComp', color: AppTheme.errorText),
                                    DonutSegment(label: 'Customer Reviews', value: ratingCnt.toDouble(), displayValue: '$ratingCnt', color: AppTheme.warningText),
                                  ],
                                ),
                                right: AnimatedBarKpiGraph(
                                  title: 'Top Performing Dishes (Orders)',
                                  subtitle: 'Highest ordered menu items for this restaurant',
                                  animationSeed: _animSeed,
                                  chartHeight: 148,
                                  items: (kpi?.topDishes ?? []).take(6).map((d) {
                                    return GraphBarItem(
                                      label: d.dishName,
                                      value: d.ordersCount.toDouble(),
                                      displayValue: '${d.ordersCount}x',
                                      sublabel: '\u20B9${d.price.toStringAsFixed(0)}',
                                      color: AppTheme.secondaryAccent,
                                    );
                                  }).toList(),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // COMPLAINTS & REVIEWS SIDE-BY-SIDE ON WEB
                              if (isWide)
                                ResponsiveSplitRow(
                                  breakpoint: 940,
                                  left: _buildSectionContainer(
                                    title: 'Recent Complaints (${kpi?.recentComplaints.length ?? 0})',
                                    child: _buildComplaintsList(kpi?.recentComplaints ?? []),
                                  ),
                                  right: _buildSectionContainer(
                                    title: 'Customer Reviews (${kpi?.recentReviews.length ?? 0})',
                                    child: _buildReviewsList(kpi?.recentReviews ?? []),
                                  ),
                                )
                              else
                                GlassContainer(
                                  borderRadius: 16,
                                  padding: EdgeInsets.zero,
                                  child: Column(
                                    children: [
                                      TabBar(
                                        controller: _tabController,
                                        tabs: const [
                                          Tab(text: 'Complaints'),
                                          Tab(text: 'Customer Reviews'),
                                        ],
                                      ),
                                      SizedBox(
                                        height: 240,
                                        child: TabBarView(
                                          controller: _tabController,
                                          children: [
                                            SingleChildScrollView(padding: const EdgeInsets.all(12), child: _buildComplaintsList(kpi?.recentComplaints ?? [])),
                                            SingleChildScrollView(padding: const EdgeInsets.all(12), child: _buildReviewsList(kpi?.recentReviews ?? [])),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionContainer({required String title, required Widget child}) {
    return GlassContainer(
      borderRadius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.bold)),
          const Divider(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildComplaintsList(List<RestaurantComplaint> complaints) {
    if (complaints.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: Text('No complaints in database for this store.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12))),
      );
    }
    return Column(
      children: complaints.map((complaint) {
        final isOpen = complaint.status == 'OPEN';
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppTheme.surfaceElevated,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.borderLight),
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: isOpen ? AppTheme.errorBg : AppTheme.successBg,
                radius: 15,
                child: Icon(isOpen ? Icons.warning_amber : Icons.check_circle_outline, size: 15, color: isOpen ? AppTheme.errorText : AppTheme.successText),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(complaint.customerName, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12, fontWeight: FontWeight.bold)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: isOpen ? AppTheme.errorBg : AppTheme.successBg, borderRadius: BorderRadius.circular(5)),
                          child: Text(complaint.status, style: TextStyle(color: isOpen ? AppTheme.errorText : AppTheme.successText, fontSize: 9, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text('${complaint.issueType}: ${complaint.description}', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11), maxLines: 2, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildReviewsList(List<RestaurantReview> reviews) {
    if (reviews.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: Text('No customer reviews recorded in database.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12))),
      );
    }
    return Column(
      children: reviews.map((review) {
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppTheme.surfaceElevated,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.borderLight),
          ),
          child: Row(
            children: [
              const CircleAvatar(
                backgroundColor: AppTheme.warningBg,
                radius: 15,
                child: Icon(Icons.star, size: 15, color: AppTheme.warningText),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(review.customerName, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12, fontWeight: FontWeight.bold)),
                        Text('${review.rating} \u2605', style: const TextStyle(color: AppTheme.warningText, fontSize: 11, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text('${review.comment} (${review.timestamp})', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11), maxLines: 2, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}