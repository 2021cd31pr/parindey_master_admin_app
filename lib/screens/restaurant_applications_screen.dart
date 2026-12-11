import 'package:flutter/material.dart';
import '../models/restaurant_application.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_kpi_graphs.dart';
import '../widgets/dark_loading_widgets.dart';
import '../widgets/glass_container.dart';
import '../widgets/web_responsive_layout.dart';
import 'application_detail_screen.dart';

class RestaurantApplicationsScreen extends StatefulWidget {
  final bool embedded;

  const RestaurantApplicationsScreen({super.key, this.embedded = false});

  @override
  State<RestaurantApplicationsScreen> createState() => _RestaurantApplicationsScreenState();
}

class _RestaurantApplicationsScreenState extends State<RestaurantApplicationsScreen> {
  final ApiService _apiService = ApiService();

  List<RestaurantApplication> _applications = [];
  bool _isLoading = true;
  bool _isRefreshing = false;
  int _animSeed = 0;
  String _selectedTab = 'PENDING';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadApplications();
  }

  Future<void> _loadApplications() async {
    if (_applications.isEmpty) {
      setState(() => _isLoading = true);
    } else {
      setState(() => _isRefreshing = true);
    }

    try {
      final fetched = await _apiService.fetchRestaurantApplications();
      if (mounted) {
        setState(() {
          _applications = fetched;
          _isLoading = false;
          _isRefreshing = false;
          _animSeed++;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isRefreshing = false;
        });
      }
    }
  }

  List<RestaurantApplication> _filterApplications(String status) {
    Iterable<RestaurantApplication> base = status == 'ALL'
        ? _applications
        : _applications.where((a) => a.status == status);
    if (_searchQuery.trim().isEmpty) return base.toList();
    final q = _searchQuery.toLowerCase();
    return base.where((a) {
      return a.restaurantName.toLowerCase().contains(q) ||
          a.ownerFullName.toLowerCase().contains(q) ||
          a.cityName.toLowerCase().contains(q) ||
          a.ownerPhone.contains(q);
    }).toList();
  }

  void _openDetailScreen(RestaurantApplication app) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => ApplicationDetailScreen(
          application: app,
          onUpdated: _loadApplications,
        ),
      ),
    ).then((_) => _loadApplications());
  }

  Widget _buildBody() {
    final pendingCount = _applications.where((a) => a.status == 'PENDING').length;
    final approvedCount = _applications.where((a) => a.status == 'APPROVED').length;
    final rejectedCount = _applications.where((a) => a.status == 'REJECTED').length;
    final filtered = _filterApplications(_selectedTab);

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
                const Icon(Icons.storefront, color: AppTheme.primaryAccent, size: 22),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('SHOP APPROVAL & ONBOARDING', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
                      Text('Review merchant onboarding applications, FSSAI docs & login provisioning', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh, color: AppTheme.textPrimary),
                  onPressed: _loadApplications,
                  tooltip: 'Refresh Applications',
                ),
              ],
            ),
          ),
        TopSyncProgressBar(active: _isRefreshing, label: 'Refreshing onboarding applications...'),
        Expanded(
          child: _isLoading && _applications.isEmpty
              ? const DarkPulseLoader(
                  message: 'Loading merchant applications...',
                  subMessage: 'Checking pending approvals & credentials',
                )
              : RefreshIndicator(
                  color: AppTheme.secondaryAccent,
                  backgroundColor: AppTheme.surfaceColor,
                  onRefresh: _loadApplications,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: WebPageBody(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ResponsiveSplitRow(
                            breakpoint: 880,
                            left: AnimatedDonutKpiGraph(
                              title: 'Application Review Funnel',
                              subtitle: 'Pending vs Approved vs Rejected partner shops',
                              animationSeed: _animSeed,
                              centerTitle: 'Applications',
                              centerValue: '${_applications.length}',
                              segments: [
                                DonutSegment(label: 'Pending Review', value: pendingCount.toDouble(), displayValue: '$pendingCount', color: AppTheme.warningText),
                                DonutSegment(label: 'Approved', value: approvedCount.toDouble(), displayValue: '$approvedCount', color: AppTheme.successText),
                                DonutSegment(label: 'Rejected', value: rejectedCount.toDouble(), displayValue: '$rejectedCount', color: AppTheme.errorText),
                              ],
                            ),
                            right: AnimatedBarKpiGraph(
                              title: 'Onboarding Volume Comparison',
                              subtitle: 'Shop pipeline counts across states',
                              animationSeed: _animSeed,
                              chartHeight: 148,
                              items: [
                                GraphBarItem(label: 'Pending', value: pendingCount.toDouble(), displayValue: '$pendingCount', color: AppTheme.warningText),
                                GraphBarItem(label: 'Approved', value: approvedCount.toDouble(), displayValue: '$approvedCount', color: AppTheme.successText),
                                GraphBarItem(label: 'Rejected', value: rejectedCount.toDouble(), displayValue: '$rejectedCount', color: AppTheme.errorText),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          GlassContainer(
                            borderRadius: 14,
                            padding: const EdgeInsets.all(12),
                            child: ResponsiveSplitRow(
                              breakpoint: 800,
                              leftFlex: 6,
                              rightFlex: 4,
                              left: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    _filterChip('PENDING', 'Pending ($pendingCount)', AppTheme.warningText),
                                    _filterChip('APPROVED', 'Approved ($approvedCount)', AppTheme.successText),
                                    _filterChip('REJECTED', 'Rejected ($rejectedCount)', AppTheme.errorText),
                                    _filterChip('ALL', 'All (${_applications.length})', AppTheme.primaryAccent),
                                  ],
                                ),
                              ),
                              right: TextField(
                                decoration: const InputDecoration(
                                  hintText: 'Search shop, owner, phone, city...',
                                  prefixIcon: Icon(Icons.search, size: 18),
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                ),
                                onChanged: (v) => setState(() => _searchQuery = v),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          if (filtered.isEmpty)
                            GlassContainer(
                              borderRadius: 14,
                              padding: const EdgeInsets.all(28),
                              child: const Center(
                                child: Text('No merchant applications in this queue.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                              ),
                            )
                          else
                            ResponsiveGrid(
                              maxColumns: 3,
                              children: filtered.map((app) {
                                final isPending = app.status == 'PENDING';
                                final isApproved = app.status == 'APPROVED';
                                return GlassContainer(
                                  borderRadius: 14,
                                  padding: const EdgeInsets.all(14),
                                  onTap: () => _openDetailScreen(app),
                                  child: Row(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: SizedBox(
                                          width: 58,
                                          height: 58,
                                          child: app.imageUrl.isNotEmpty
                                              ? Image.network(
                                                  app.imageUrl,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (_, _, _) => Container(
                                                    color: AppTheme.surfaceElevated,
                                                    child: const Icon(Icons.storefront, color: AppTheme.textSecondary),
                                                  ),
                                                )
                                              : Container(
                                                  color: AppTheme.surfaceElevated,
                                                  child: const Icon(Icons.storefront, color: AppTheme.textSecondary),
                                                ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    app.restaurantName,
                                                    style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.bold),
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: isPending ? AppTheme.warningBg : (isApproved ? AppTheme.successBg : AppTheme.errorBg),
                                                    borderRadius: BorderRadius.circular(6),
                                                  ),
                                                  child: Text(
                                                    app.status,
                                                    style: TextStyle(
                                                      color: isPending ? AppTheme.warningText : (isApproved ? AppTheme.successText : AppTheme.errorText),
                                                      fontSize: 9,
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Owner: ${app.ownerFullName} (${app.ownerPhone})',
                                              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 2),
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Text('City: ${app.cityName.isNotEmpty ? app.cityName : "N/A"}', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                                                const Icon(Icons.chevron_right, size: 16, color: AppTheme.secondaryAccent),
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

  Widget _filterChip(String key, String label, Color accent) {
    final selected = _selectedTab == key;
    return GestureDetector(
      onTap: () => setState(() => _selectedTab = key),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.2) : AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? accent : AppTheme.borderLight),
        ),
        child: Text(
          label,
          style: TextStyle(color: selected ? accent : AppTheme.textSecondary, fontSize: 11, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.embedded) return _buildBody();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('SHOP APPROVAL & ONBOARDING'),
        backgroundColor: AppTheme.surfaceColor,
        foregroundColor: AppTheme.textPrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.textPrimary),
            onPressed: _loadApplications,
            tooltip: 'Refresh Applications',
          ),
        ],
      ),
      body: _buildBody(),
    );
  }
}