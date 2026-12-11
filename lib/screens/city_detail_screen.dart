import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/city.dart';
import '../providers/admin_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/add_restaurant_dialog.dart';
import '../widgets/animated_kpi_graphs.dart';
import '../widgets/dark_loading_widgets.dart';
import '../widgets/glass_container.dart';
import '../widgets/manage_credentials_dialog.dart';
import '../widgets/web_responsive_layout.dart';
import 'restaurant_dashboard_screen.dart';

class CityDetailScreen extends StatefulWidget {
  final City city;

  const CityDetailScreen({super.key, required this.city});

  @override
  State<CityDetailScreen> createState() => _CityDetailScreenState();
}

class _CityDetailScreenState extends State<CityDetailScreen> {
  int _animSeed = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadRestaurants();
    });
  }

  Future<void> _loadRestaurants() async {
    await Provider.of<AdminProvider>(context, listen: false).fetchRestaurants(widget.city.id);
    if (mounted) {
      setState(() => _animSeed++);
    }
  }

  void _showAddRestaurantDialog() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AddRestaurantDialog(cityId: widget.city.id),
    ).then((_) => _loadRestaurants());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text('${widget.city.name.toUpperCase()} RESTAURANTS'),
        backgroundColor: AppTheme.surfaceColor,
        foregroundColor: AppTheme.textPrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.textPrimary),
            onPressed: _loadRestaurants,
            tooltip: 'Refresh Restaurants',
          ),
          Padding(
            padding: const EdgeInsets.only(right: 10, top: 8, bottom: 8),
            child: ElevatedButton.icon(
              onPressed: _showAddRestaurantDialog,
              icon: const Icon(Icons.restaurant, size: 15),
              label: const Text('+ Restaurant', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
      body: Consumer<AdminProvider>(
        builder: (context, adminProvider, child) {
          final restaurants = adminProvider.getRestaurantsForCity(widget.city.id);
          final error = adminProvider.errorMessage;

          if (adminProvider.isLoading && restaurants.isEmpty) {
            return DarkPulseLoader(
              message: 'Loading restaurants in ${widget.city.name}...',
              subMessage: 'Syncing partner metrics & status',
            );
          }

          final activeCount = restaurants.where((r) => r.active).length;
          final inactiveCount = restaurants.length - activeCount;

          return Column(
            children: [
              TopSyncProgressBar(active: adminProvider.isLoading, label: 'Refreshing ${widget.city.name} restaurants...'),
              Expanded(
                child: RefreshIndicator(
                  color: AppTheme.secondaryAccent,
                  backgroundColor: AppTheme.surfaceColor,
                  onRefresh: _loadRestaurants,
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
                                  Expanded(
                                    child: Text('Backend Exception:\n$error', style: const TextStyle(color: AppTheme.errorText, fontSize: 12)),
                                  ),
                                ],
                              ),
                            ),

                          if (restaurants.isNotEmpty) ...[
                            ResponsiveSplitRow(
                              breakpoint: 860,
                              left: AnimatedDonutKpiGraph(
                                title: '${widget.city.name} Partner Status',
                                subtitle: 'Active vs Paused restaurants',
                                animationSeed: _animSeed,
                                centerTitle: 'Total Shops',
                                centerValue: '${restaurants.length}',
                                segments: [
                                  DonutSegment(label: 'Active', value: activeCount.toDouble(), displayValue: '$activeCount', color: AppTheme.successText),
                                  DonutSegment(label: 'Inactive', value: inactiveCount.toDouble(), displayValue: '$inactiveCount', color: AppTheme.errorText),
                                ],
                              ),
                              right: AnimatedBarKpiGraph(
                                title: 'Top Rated Shops in ${widget.city.name}',
                                subtitle: 'Customer rating comparison (out of 5.0)',
                                animationSeed: _animSeed,
                                chartHeight: 148,
                                items: restaurants.take(5).map((r) {
                                  return GraphBarItem(
                                    label: r.name,
                                    value: r.rating,
                                    displayValue: r.rating.toStringAsFixed(1),
                                    color: r.active ? AppTheme.warningText : AppTheme.textSecondary,
                                  );
                                }).toList(),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],

                          if (restaurants.isEmpty && error == null)
                            GlassContainer(
                              borderRadius: 16,
                              padding: const EdgeInsets.all(32),
                              child: Center(
                                child: Column(
                                  children: [
                                    const Text(
                                      'No restaurants registered in this city yet.\nTap + Restaurant to onboard one.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                                    ),
                                    const SizedBox(height: 14),
                                    ElevatedButton.icon(
                                      onPressed: _showAddRestaurantDialog,
                                      icon: const Icon(Icons.add, size: 16),
                                      label: const Text('Add Restaurant'),
                                    ),
                                  ],
                                ),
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
                                        builder: (context) => RestaurantDashboardScreen(restaurant: restaurant),
                                      ),
                                    ).then((_) => _loadRestaurants());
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
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              restaurant.name,
                                              style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.bold),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            if (restaurant.address.isNotEmpty)
                                              Text(
                                                restaurant.address,
                                                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                const Icon(Icons.star, size: 12, color: AppTheme.warningText),
                                                const SizedBox(width: 3),
                                                Text('${restaurant.rating} (${restaurant.ratingCount})', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10)),
                                                const SizedBox(width: 8),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                                  decoration: BoxDecoration(
                                                    color: restaurant.active ? AppTheme.successBg : AppTheme.errorBg,
                                                    borderRadius: BorderRadius.circular(4),
                                                  ),
                                                  child: Text(
                                                    restaurant.active ? 'ACTIVE' : 'PAUSED',
                                                    style: TextStyle(color: restaurant.active ? AppTheme.successText : AppTheme.errorText, fontSize: 9, fontWeight: FontWeight.bold),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Manage Owner Login Credentials',
                                        icon: const Icon(Icons.vpn_key_outlined, color: AppTheme.textSecondary, size: 20),
                                        onPressed: () {
                                          showDialog(
                                            context: context,
                                            barrierDismissible: true,
                                            builder: (ctx) => ManageCredentialsDialog(
                                              restaurant: restaurant,
                                              onSaved: (updated) {
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(content: Text('Credentials updated for ${updated.restaurantName}'), backgroundColor: AppTheme.successText),
                                                );
                                                _loadRestaurants();
                                              },
                                            ),
                                          );
                                        },
                                      ),
                                      const Icon(Icons.chevron_right, color: AppTheme.secondaryAccent),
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
      ),
    );
  }
}