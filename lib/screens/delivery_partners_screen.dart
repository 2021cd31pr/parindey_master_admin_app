import 'package:flutter/material.dart';
import '../models/city.dart';
import '../models/delivery_partner.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/add_delivery_partner_dialog.dart';
import '../widgets/glass_container.dart';
import 'rider_detail_history_screen.dart';
import 'rider_hisab_screen.dart';

class DeliveryPartnersScreen extends StatefulWidget {
  const DeliveryPartnersScreen({super.key});

  @override
  State<DeliveryPartnersScreen> createState() => _DeliveryPartnersScreenState();
}

class _DeliveryPartnersScreenState extends State<DeliveryPartnersScreen> {
  final ApiService _apiService = ApiService();

  List<City> _cities = [];
  List<DeliveryPartner> _partners = [];
  String? _selectedCityId;
  bool _availableOnly = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);

    try {
      final citiesFuture = _apiService.fetchCities();
      final partnersFuture = _apiService.fetchDeliveryPartners(
        cityId: _selectedCityId,
        availableOnly: _availableOnly ? true : null,
      );

      final citiesResult = await citiesFuture;
      final partnersResult = await partnersFuture.catchError((_) => <DeliveryPartner>[]);
      partnersResult.sort(DeliveryPartner.compareFreeFirst);

      if (mounted) {
        setState(() {
          _cities = citiesResult;
          _partners = partnersResult;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load delivery partners: $e')),
        );
      }
    }
  }

  Future<void> _loadPartners() async {
    try {
      final fetched = await _apiService.fetchDeliveryPartners(
        cityId: _selectedCityId,
        availableOnly: _availableOnly ? true : null,
      );
      fetched.sort(DeliveryPartner.compareFreeFirst);
      if (mounted) {
        setState(() {
          _partners = fetched;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading riders: $e')),
        );
      }
    }
  }

  void _showAddPartnerDialog() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AddDeliveryPartnerDialog(
        cities: _cities,
        initialCityId: _selectedCityId,
        onPartnerCreated: _loadPartners,
      ),
    );
  }

  Future<void> _togglePartnerStatus(DeliveryPartner partner, {bool? newActive, bool? newAvailable}) async {
    final activeVal = newActive ?? partner.active;
    final availableVal = newAvailable ?? partner.available;

    setState(() {
      final idx = _partners.indexWhere((p) => p.id == partner.id);
      if (idx != -1) {
        _partners[idx] = DeliveryPartner(
          id: partner.id,
          name: partner.name,
          phone: partner.phone,
          cityId: partner.cityId,
          cityName: partner.cityName,
          vehicleNumber: partner.vehicleNumber,
          drivingLicenseNumber: partner.drivingLicenseNumber,
          age: partner.age,
          userId: partner.userId,
          active: activeVal,
          available: availableVal,
          rating: partner.rating,
          totalDeliveries: partner.totalDeliveries,
          activeOrderCount: partner.activeOrderCount,
          createdAt: partner.createdAt,
        );
      }
    });

    try {
      await _apiService.updateDeliveryPartner(
        partnerId: partner.id,
        name: partner.name,
        phone: partner.phone,
        vehicleNumber: partner.vehicleNumber,
        active: activeVal,
        available: availableVal,
      );
    } catch (e) {
      _loadPartners();
    }
  }

  Future<void> _deletePartner(DeliveryPartner partner) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Delivery Partner?'),
        content: Text('Are you sure you want to delete "${partner.name}" (${partner.phone})?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorText, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _apiService.deleteDeliveryPartner(partner.id);
        _loadPartners();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Rider "${partner.name}" deleted.')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Delete failed: $e'), backgroundColor: AppTheme.errorText),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('DELIVERY PARTNERS'),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0.5,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.textPrimary),
            onPressed: _loadInitialData,
            tooltip: 'Refresh Riders',
          ),
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.successText,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (ctx) => const RiderHisabScreen()),
                );
              },
              icon: const Icon(Icons.payments, size: 16),
              label: const Text('Rider Hisab', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ),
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
              onPressed: _showAddPartnerDialog,
              icon: const Icon(Icons.two_wheeler, size: 16),
              label: const Text('+ Rider', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppTheme.primaryAccent),
                  SizedBox(height: 16),
                  Text('Loading delivery partners...', style: TextStyle(color: AppTheme.textSecondary)),
                ],
              ),
            )
          : RefreshIndicator(
              color: AppTheme.primaryAccent,
              onRefresh: _loadInitialData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GlassContainer(
                      borderRadius: 12,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(
                        children: [
                          const Icon(Icons.location_city, color: AppTheme.primaryAccent, size: 18),
                          const SizedBox(width: 8),
                          const Text(
                            'Filter City:',
                            style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.bold, fontSize: 13),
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
                                child: DropdownButton<String?>(
                                  value: _selectedCityId,
                                  isExpanded: true,
                                  hint: const Text('All Cities', style: TextStyle(fontSize: 13)),
                                  items: [
                                    const DropdownMenuItem<String?>(
                                      value: null,
                                      child: Text('All Cities', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                                    ),
                                    ..._cities.map((city) {
                                      return DropdownMenuItem<String?>(
                                        value: city.id,
                                        child: Text(city.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                                      );
                                    }),
                                  ],
                                  onChanged: (newCityId) {
                                    setState(() => _selectedCityId = newCityId);
                                    _loadPartners();
                                  },
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilterChip(
                            selected: _availableOnly,
                            label: const Text('Online Only', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                            selectedColor: AppTheme.successBg,
                            checkmarkColor: AppTheme.successText,
                            onSelected: (val) {
                              setState(() => _availableOnly = val);
                              _loadPartners();
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Registered Riders (${_partners.length})',
                          style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    if (_partners.isEmpty)
                      SizedBox(
                        height: 200,
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.two_wheeler, size: 48, color: AppTheme.textSecondary),
                              const SizedBox(height: 12),
                              const Text(
                                'No delivery partners registered in this city.\nClick "+ Rider" to onboard one.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                              ),
                              const SizedBox(height: 14),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.primaryAccent,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: _showAddPartnerDialog,
                                icon: const Icon(Icons.two_wheeler, size: 16),
                                label: const Text('+ Rider'),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _partners.length,
                        itemBuilder: (ctx, idx) {
                          final partner = _partners[idx];

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (ctx) => RiderDetailHistoryScreen(
                                      partnerId: partner.id,
                                      phone: partner.phone,
                                      initialPartner: partner,
                                    ),
                                  ),
                                ).then((_) => _loadPartners());
                              },
                              child: GlassContainer(
                                borderRadius: 14,
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        backgroundColor: partner.available ? AppTheme.successBg : const Color(0xFFF1F5F9),
                                        radius: 20,
                                        child: Icon(
                                          Icons.two_wheeler,
                                          color: partner.available ? AppTheme.successText : AppTheme.textSecondary,
                                          size: 20,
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
                                                    partner.name,
                                                    style: const TextStyle(
                                                      color: AppTheme.textPrimary,
                                                      fontSize: 14,
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: partner.isFree ? AppTheme.successBg : AppTheme.warningBg,
                                                        borderRadius: BorderRadius.circular(6),
                                                      ),
                                                      child: Text(
                                                        partner.isFree
                                                            ? 'FREE \u2022 0 ORDERS'
                                                            : '${partner.activeOrderCount} ACTIVE',
                                                        style: TextStyle(
                                                          color: partner.isFree ? AppTheme.successText : AppTheme.warningText,
                                                          fontSize: 9,
                                                          fontWeight: FontWeight.bold,
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: partner.available ? AppTheme.successBg : AppTheme.warningBg,
                                                        borderRadius: BorderRadius.circular(6),
                                                      ),
                                                      child: Text(
                                                        partner.available ? 'ONLINE & DUTY' : 'OFFLINE',
                                                        style: TextStyle(
                                                          color: partner.available ? AppTheme.successText : AppTheme.warningText,
                                                          fontSize: 9,
                                                          fontWeight: FontWeight.bold,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '📞 ${partner.phone}',
                                              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Divider(color: AppTheme.borderLight, height: 16),

                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      _buildBadge('Vehicle', partner.vehicleNumber.isNotEmpty ? partner.vehicleNumber : 'N/A'),
                                      _buildBadge('DL No', partner.drivingLicenseNumber.isNotEmpty ? partner.drivingLicenseNumber : 'N/A'),
                                      _buildBadge('Age', '${partner.age} yrs'),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: AppTheme.warningBg,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(Icons.star, size: 12, color: AppTheme.warningText),
                                            const SizedBox(width: 2),
                                            Text(
                                              '${partner.rating.toStringAsFixed(1)} (${partner.totalDeliveries})',
                                              style: const TextStyle(color: AppTheme.warningText, fontSize: 10, fontWeight: FontWeight.bold),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),

                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Row(
                                          children: [
                                            const Text('Active:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500)),
                                            Transform.scale(
                                              scale: 0.8,
                                              child: Switch(
                                                value: partner.active,
                                                activeTrackColor: AppTheme.primaryAccent,
                                                onChanged: (val) => _togglePartnerStatus(partner, newActive: val),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            const Text('Duty:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500)),
                                            Transform.scale(
                                              scale: 0.8,
                                              child: Switch(
                                                value: partner.available,
                                                activeTrackColor: AppTheme.successText,
                                                onChanged: (val) => _togglePartnerStatus(partner, newAvailable: val),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline, color: AppTheme.errorText, size: 20),
                                        onPressed: () => _deletePartner(partner),
                                        tooltip: 'Delete Rider',
                                      ),
                                    ],
                                  ),
                                  const Divider(color: AppTheme.borderLight, height: 12),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Row(
                                        children: [
                                          Icon(Icons.analytics_outlined, size: 14, color: AppTheme.primaryAccent),
                                          SizedBox(width: 5),
                                          Text(
                                            'Tap to view Delivery KPIs & Payout Due',
                                            style: TextStyle(
                                              color: AppTheme.primaryAccent,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const Icon(Icons.chevron_right, size: 18, color: AppTheme.primaryAccent),
                                    ],
                                  ),
                                ],
                              ),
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

  Widget _buildBadge(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 9), overflow: TextOverflow.ellipsis),
          Text(value, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 11, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}
