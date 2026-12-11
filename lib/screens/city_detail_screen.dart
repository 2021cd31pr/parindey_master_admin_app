import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/city.dart';
import '../providers/admin_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/add_restaurant_dialog.dart';
import '../widgets/glass_container.dart';
import '../widgets/manage_credentials_dialog.dart';
import 'restaurant_dashboard_screen.dart';

class CityDetailScreen extends StatefulWidget {
  final City city;

  const CityDetailScreen({super.key, required this.city});

  @override
  State<CityDetailScreen> createState() => _CityDetailScreenState();
}

class _CityDetailScreenState extends State<CityDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadRestaurants();
    });
  }

  Future<void> _loadRestaurants() async {
    await Provider.of<AdminProvider>(context, listen: false)
        .fetchRestaurants(widget.city.id);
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
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0.5,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.textPrimary),
            onPressed: _loadRestaurants,
            tooltip: 'Refresh Restaurants',
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryAccent,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: _showAddRestaurantDialog,
              icon: const Icon(Icons.restaurant, size: 16),
              label: const Text('+ Restaurant', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
      body: Consumer<AdminProvider>(
        builder: (context, adminProvider, child) {
          if (adminProvider.isLoading &&
              adminProvider.getRestaurantsForCity(widget.city.id).isEmpty) {
            return const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryAccent),
            );
          }

          final restaurants = adminProvider.getRestaurantsForCity(widget.city.id);
          final error = adminProvider.errorMessage;

          return RefreshIndicator(
            color: AppTheme.primaryAccent,
            backgroundColor: Colors.white,
            onRefresh: _loadRestaurants,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                              'Backend Exception:\n$error',
                              style: const TextStyle(color: AppTheme.errorText, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (restaurants.isEmpty && error == null)
                    SizedBox(
                      height: 250,
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'No restaurants registered in this city yet.\nTap + Restaurant to onboard one.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                            ),
                            const SizedBox(height: 14),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.primaryAccent,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: _showAddRestaurantDialog,
                              icon: const Icon(Icons.add, size: 16),
                              label: const Text('Add Restaurant'),
                            ),
                          ],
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
                                    width: 50,
                                    height: 50,
                                    child: restaurant.imageUrl.isNotEmpty
                                        ? Image.network(
                                            restaurant.imageUrl,
                                            fit: BoxFit.cover,
                                            errorBuilder: (ctx, e, st) => Container(
                                              color: const Color(0xFFF1F5F9),
                                              child: const Icon(Icons.restaurant,
                                                  color: AppTheme.textPrimary),
                                            ),
                                          )
                                        : Container(
                                            color: const Color(0xFFF1F5F9),
                                            child: const Icon(Icons.restaurant,
                                                color: AppTheme.textPrimary),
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
                                        style: const TextStyle(
                                          color: AppTheme.textPrimary,
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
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
                                      const SizedBox(height: 2),
                                      Row(
                                        children: [
                                          const Icon(Icons.star,
                                              size: 12, color: AppTheme.warningText),
                                          const SizedBox(width: 2),
                                          Text(
                                            '${restaurant.rating} (${restaurant.ratingCount} reviews)',
                                            style: const TextStyle(
                                              color: AppTheme.textSecondary,
                                              fontSize: 10,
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
                                            SnackBar(
                                              content: Text('Credentials updated for ${updated.restaurantName}'),
                                              backgroundColor: AppTheme.successText,
                                            ),
                                          );
                                        },
                                      ),
                                    );
                                  },
                                ),
                                const Column(
                                  children: [
                                    Text(
                                      'VIEW KPI',
                                      style: TextStyle(
                                        color: AppTheme.primaryAccent,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Icon(Icons.chevron_right, color: AppTheme.primaryAccent),
                                  ],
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
}
