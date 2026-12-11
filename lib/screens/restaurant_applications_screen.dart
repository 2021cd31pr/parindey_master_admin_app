import 'package:flutter/material.dart';
import '../models/restaurant_application.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_container.dart';
import 'application_detail_screen.dart';

class RestaurantApplicationsScreen extends StatefulWidget {
  const RestaurantApplicationsScreen({super.key});

  @override
  State<RestaurantApplicationsScreen> createState() => _RestaurantApplicationsScreenState();
}

class _RestaurantApplicationsScreenState extends State<RestaurantApplicationsScreen>
    with SingleTickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  late TabController _tabController;

  List<RestaurantApplication> _applications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadApplications();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadApplications() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final fetched = await _apiService.fetchRestaurantApplications();
      if (mounted) {
        setState(() {
          final approvedIds = _applications.where((a) => a.status == 'APPROVED').map((a) => a.id).toSet();
          final rejectedIds = _applications.where((a) => a.status == 'REJECTED').map((a) => a.id).toSet();

          _applications = fetched.map((app) {
            if (approvedIds.contains(app.id)) {
              return RestaurantApplication(
                id: app.id,
                restaurantName: app.restaurantName,
                description: app.description,
                address: app.address,
                cityName: app.cityName,
                latitude: app.latitude,
                longitude: app.longitude,
                foodLicenseNumber: app.foodLicenseNumber,
                imageUrl: app.imageUrl,
                ownerFullName: app.ownerFullName,
                ownerPhone: app.ownerPhone,
                ownerEmail: app.ownerEmail,
                status: 'APPROVED',
                assignedUsername: app.assignedUsername,
                createdAt: app.createdAt,
              );
            }
            if (rejectedIds.contains(app.id)) {
              return RestaurantApplication(
                id: app.id,
                restaurantName: app.restaurantName,
                description: app.description,
                address: app.address,
                cityName: app.cityName,
                latitude: app.latitude,
                longitude: app.longitude,
                foodLicenseNumber: app.foodLicenseNumber,
                imageUrl: app.imageUrl,
                ownerFullName: app.ownerFullName,
                ownerPhone: app.ownerPhone,
                ownerEmail: app.ownerEmail,
                status: 'REJECTED',
                rejectionReason: app.rejectionReason,
                createdAt: app.createdAt,
              );
            }
            return app;
          }).toList();

          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _markApprovedLocally(RestaurantApplication app) {
    setState(() {
      final idx = _applications.indexWhere((a) => a.id == app.id);
      if (idx != -1) {
        _applications[idx] = RestaurantApplication(
          id: app.id,
          restaurantName: app.restaurantName,
          description: app.description,
          address: app.address,
          cityName: app.cityName,
          latitude: app.latitude,
          longitude: app.longitude,
          foodLicenseNumber: app.foodLicenseNumber,
          imageUrl: app.imageUrl,
          ownerFullName: app.ownerFullName,
          ownerPhone: app.ownerPhone,
          ownerEmail: app.ownerEmail,
          status: 'APPROVED',
          assignedUsername: app.assignedUsername,
          createdAt: app.createdAt,
        );
      }
    });
  }

  List<RestaurantApplication> _filterApplications(String status) {
    if (status == 'ALL') return _applications;
    return _applications.where((a) => a.status == status).toList();
  }

  void _openDetailScreen(RestaurantApplication app) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => ApplicationDetailScreen(
          application: app,
          onUpdated: () {
            _markApprovedLocally(app);
            _loadApplications();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('SHOP APPROVAL & ONBOARDING'),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0.5,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.textPrimary),
            onPressed: _loadApplications,
            tooltip: 'Refresh Applications',
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              indicatorColor: AppTheme.primaryAccent,
              labelColor: AppTheme.primaryAccent,
              unselectedLabelColor: AppTheme.textSecondary,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              tabs: const [
                Tab(text: '⏳ Pending'),
                Tab(text: '✅ Approved'),
                Tab(text: '❌ Rejected'),
                Tab(text: 'All Shops'),
              ],
            ),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppTheme.primaryAccent),
                  SizedBox(height: 16),
                  Text('Loading shop onboarding applications...', style: TextStyle(color: AppTheme.textSecondary)),
                ],
              ),
            )
          : TabBarView(
              controller: _tabController,
              children: [
                _buildApplicationsList('PENDING', 'No pending shop applications awaiting verification.'),
                _buildApplicationsList('APPROVED', 'No approved restaurants yet.'),
                _buildApplicationsList('REJECTED', 'No rejected applications recorded.'),
                _buildApplicationsList('ALL', 'No shop applications found in database.'),
              ],
            ),
    );
  }

  Widget _buildApplicationsList(String statusFilter, String emptyMsg) {
    final filtered = _filterApplications(statusFilter);

    if (filtered.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.storefront, size: 48, color: AppTheme.textSecondary),
              const SizedBox(height: 12),
              Text(
                emptyMsg,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryAccent,
                  foregroundColor: Colors.white,
                ),
                onPressed: _loadApplications,
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Refresh Applications'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: AppTheme.primaryAccent,
      onRefresh: _loadApplications,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: filtered.length,
        itemBuilder: (ctx, idx) {
          final app = filtered[idx];
          final isPending = app.status == 'PENDING';
          final isApproved = app.status == 'APPROVED';

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            child: GlassContainer(
              borderRadius: 14,
              padding: const EdgeInsets.all(12),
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
                              errorBuilder: (c, e, s) => Container(
                                color: const Color(0xFFF1F5F9),
                                child: const Icon(Icons.storefront, color: AppTheme.textPrimary),
                              ),
                            )
                          : Container(
                              color: const Color(0xFFF1F5F9),
                              child: const Icon(Icons.storefront, color: AppTheme.textPrimary),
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
                                app.restaurantName,
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: isPending
                                    ? AppTheme.warningBg
                                    : (isApproved ? AppTheme.successBg : AppTheme.errorBg),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                app.status,
                                style: TextStyle(
                                  color: isPending
                                      ? AppTheme.warningText
                                      : (isApproved ? AppTheme.successText : AppTheme.errorText),
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Owner: ${app.ownerFullName} (${app.ownerPhone})',
                          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'City: ${app.cityName.isNotEmpty ? app.cityName : "N/A"}',
                              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                            ),
                            const Icon(Icons.chevron_right, size: 16, color: AppTheme.textSecondary),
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
    );
  }
}
