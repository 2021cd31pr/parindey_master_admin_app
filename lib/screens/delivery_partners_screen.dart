import 'package:flutter/material.dart';

import '../models/city.dart';
import '../models/delivery_partner.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/add_delivery_partner_dialog.dart';
import '../widgets/animated_kpi_graphs.dart';
import '../widgets/dark_loading_widgets.dart';
import '../widgets/glass_container.dart';
import '../widgets/record_rider_collection_settlement_dialog.dart';
import '../widgets/web_responsive_layout.dart';
import 'rider_detail_history_screen.dart';
import 'rider_hisab_screen.dart';

class DeliveryPartnersScreen extends StatefulWidget {
  final bool embedded;

  const DeliveryPartnersScreen({super.key, this.embedded = false});

  @override
  State<DeliveryPartnersScreen> createState() => _DeliveryPartnersScreenState();
}

class _DeliveryPartnersScreenState extends State<DeliveryPartnersScreen> {
  final ApiService _apiService = ApiService();

  List<City> _cities = [];
  List<DeliveryPartner> _partners = [];
  String? _selectedCityId;
  bool _availableOnly = false;
  String _searchQuery = '';
  bool _isLoading = true;
  bool _isRefreshing = false;
  bool _isMutating = false;
  int _animSeed = 0;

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
      final partnersResult = await partnersFuture.catchError(
        (_) => <DeliveryPartner>[],
      );
      partnersResult.sort(DeliveryPartner.compareFreeFirst);

      if (mounted) {
        setState(() {
          _cities = citiesResult;
          _partners = partnersResult;
          _isLoading = false;
          _animSeed++;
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
    setState(() => _isRefreshing = true);
    try {
      final fetched = await _apiService.fetchDeliveryPartners(
        cityId: _selectedCityId,
        availableOnly: _availableOnly ? true : null,
      );
      fetched.sort(DeliveryPartner.compareFreeFirst);
      if (mounted) {
        setState(() {
          _partners = fetched;
          _isRefreshing = false;
          _animSeed++;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isRefreshing = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error loading riders: $e')));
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

  Future<void> _togglePartnerStatus(
    DeliveryPartner partner, {
    bool? newActive,
    bool? newAvailable,
  }) async {
    final activeVal = newActive ?? partner.active;
    final availableVal = newAvailable ?? partner.available;

    setState(() => _isMutating = true);
    try {
      await _apiService.updateDeliveryPartner(
        partnerId: partner.id,
        name: partner.name,
        phone: partner.phone,
        vehicleNumber: partner.vehicleNumber,
        active: activeVal,
        available: activeVal && availableVal,
      );
      await _loadPartners();
    } catch (e) {
      await _loadPartners();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not update rider status: $e'),
            backgroundColor: AppTheme.errorText,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isMutating = false);
    }
  }

  Future<void> _deletePartner(DeliveryPartner partner) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        title: const Text('Delete Delivery Partner?'),
        content: Text(
          'Are you sure you want to delete "${partner.name}" (${partner.phone})?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorText,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isMutating = true);
      try {
        await _apiService.deleteDeliveryPartner(partner.id);
        await _loadPartners();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Rider "${partner.name}" deleted & fleet refreshed.',
              ),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Delete failed: $e'),
              backgroundColor: AppTheme.errorText,
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isMutating = false);
      }
    }
  }

  Future<void> _recordCollectionSettlement(DeliveryPartner partner) async {
    await showDialog<bool>(
      context: context,
      builder: (ctx) => RecordRiderCollectionSettlementDialog(
        partner: partner,
        onSettlementRecorded: _loadPartners,
      ),
    );
  }

  Widget _buildBody() {
    final filtered = _partners.where((p) {
      if (_searchQuery.trim().isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return p.name.toLowerCase().contains(q) ||
          p.phone.contains(q) ||
          p.cityName.toLowerCase().contains(q) ||
          p.vehicleNumber.toLowerCase().contains(q);
    }).toList();

    final onlineFree = _partners.where((p) => p.isFree).length;
    final onlineBusy = _partners
        .where(
          (p) =>
              p.active &&
              p.available &&
              !p.settlementBlocked &&
              p.activeOrderCount > 0,
        )
        .length;
    final offlineOrDisabled = _partners.length - onlineFree - onlineBusy;
    final totalActiveOrders = _partners.fold<int>(
      0,
      (s, p) => s + p.activeOrderCount,
    );
    final totalCompletedDeliveries = _partners.fold<int>(
      0,
      (s, p) => s + p.totalDeliveries,
    );

    return MutationLoadingOverlay(
      isLoading: _isMutating,
      message: 'Updating rider & refreshing fleet...',
      child: Column(
        children: [
          if (widget.embedded)
            LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 620;
                return Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 14 : 24,
                    vertical: 12,
                  ),
                  decoration: const BoxDecoration(
                    color: AppTheme.surfaceColor,
                    border: Border(
                      bottom: BorderSide(color: AppTheme.borderLight),
                    ),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.two_wheeler,
                            color: AppTheme.secondaryAccent,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'DELIVERY PARTNERS FLEET',
                                style: TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (!compact)
                                const Text(
                                  'Free riders ranked first \u2022 Click any rider for KPIs & Payout Due',
                                  style: TextStyle(
                                    color: AppTheme.textSecondary,
                                    fontSize: 11,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.successText,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (ctx) => const RiderHisabScreen(),
                                ),
                              ).then((_) => _loadPartners());
                            },
                            icon: const Icon(Icons.payments, size: 16),
                            label: Text(
                              compact ? 'Hisab' : 'Rider Hisab',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: _showAddPartnerDialog,
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text(
                              'Add Rider',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.refresh,
                              color: AppTheme.textPrimary,
                            ),
                            onPressed: _loadPartners,
                            tooltip: 'Refresh Riders',
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          TopSyncProgressBar(
            active: _isRefreshing,
            label: 'Syncing rider fleet...',
          ),
          Expanded(
            child: _isLoading
                ? const DarkPulseLoader(
                    message: 'Loading delivery partner fleet...',
                    subMessage: 'Checking active assignments & availability',
                  )
                : RefreshIndicator(
                    color: AppTheme.secondaryAccent,
                    backgroundColor: AppTheme.surfaceColor,
                    onRefresh: _loadPartners,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: WebPageBody(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ANIMATED FLEET KPI GRAPHS
                            ResponsiveSplitRow(
                              breakpoint: 880,
                              left: AnimatedDonutKpiGraph(
                                title: 'Fleet Dispatch Readiness',
                                subtitle: 'Free riders are prioritized at top of dispatch',
                                animationSeed: _animSeed,
                                centerTitle: 'Total Fleet',
                                centerValue: '${_partners.length}',
                                segments: [
                                  DonutSegment(
                                    label: 'Online & Free',
                                    value: onlineFree.toDouble(),
                                    displayValue: '$onlineFree',
                                    color: AppTheme.successText,
                                  ),
                                  DonutSegment(
                                    label: 'Busy (On Order)',
                                    value: onlineBusy.toDouble(),
                                    displayValue: '$onlineBusy',
                                    color: AppTheme.warningText,
                                  ),
                                  DonutSegment(
                                    label: 'Offline / Paused',
                                    value: offlineOrDisabled.toDouble(),
                                    displayValue: '$offlineOrDisabled',
                                    color: AppTheme.textSecondary,
                                  ),
                                ],
                              ),
                              right: AnimatedBarKpiGraph(
                                title: 'Live Fleet Telemetry',
                                subtitle: 'Capacity, active loads & cumulative deliveries',
                                animationSeed: _animSeed,
                                chartHeight: 148,
                                badgeText:
                                    '$totalCompletedDeliveries Total Deliv',
                                items: [
                                  GraphBarItem(
                                    label: 'Free Riders',
                                    value: onlineFree.toDouble(),
                                    displayValue: '$onlineFree',
                                    color: AppTheme.successText,
                                  ),
                                  GraphBarItem(
                                    label: 'Busy Riders',
                                    value: onlineBusy.toDouble(),
                                    displayValue: '$onlineBusy',
                                    color: AppTheme.warningText,
                                  ),
                                  GraphBarItem(
                                    label: 'Active Orders',
                                    value: totalActiveOrders.toDouble(),
                                    displayValue: '$totalActiveOrders',
                                    color: AppTheme.secondaryAccent,
                                  ),
                                  GraphBarItem(
                                    label: 'Offline',
                                    value: offlineOrDisabled.toDouble(),
                                    displayValue: '$offlineOrDisabled',
                                    color: AppTheme.errorText,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),

                            // FILTERS + SEARCH
                            GlassContainer(
                              borderRadius: 14,
                              padding: const EdgeInsets.all(12),
                              child: ResponsiveSplitRow(
                                breakpoint: 780,
                                leftFlex: 5,
                                rightFlex: 5,
                                left: Row(
                                  children: [
                                    Expanded(
                                      child: DropdownButtonFormField<String?>(
                                        initialValue: _selectedCityId,
                                        dropdownColor: AppTheme.surfaceElevated,
                                        decoration: const InputDecoration(
                                          labelText: 'Filter by City',
                                          isDense: true,
                                          contentPadding: EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 10,
                                          ),
                                        ),
                                        items: [
                                          const DropdownMenuItem<String?>(
                                            value: null,
                                            child: Text('All Cities'),
                                          ),
                                          ..._cities.map(
                                            (c) => DropdownMenuItem<String?>(
                                              value: c.id,
                                              child: Text(c.name),
                                            ),
                                          ),
                                        ],
                                        onChanged: (val) {
                                          setState(() => _selectedCityId = val);
                                          _loadPartners();
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    FilterChip(
                                      label: const Text(
                                        'Available Only',
                                        style: TextStyle(fontSize: 12),
                                      ),
                                      selected: _availableOnly,
                                      selectedColor: AppTheme.successBg,
                                      checkmarkColor: AppTheme.successText,
                                      backgroundColor: AppTheme.surfaceElevated,
                                      side: BorderSide(
                                        color: _availableOnly
                                            ? AppTheme.successText
                                            : AppTheme.borderLight,
                                      ),
                                      onSelected: (v) {
                                        setState(() => _availableOnly = v);
                                        _loadPartners();
                                      },
                                    ),
                                  ],
                                ),
                                right: TextField(
                                  decoration: const InputDecoration(
                                    hintText: 'Search rider name, phone, city or vehicle...',
                                    prefixIcon: Icon(Icons.search, size: 18),
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 11,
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
                                  'Registered Delivery Partners (Tap any rider for KPIs & Payout Due)',
                                  style: TextStyle(
                                    color: AppTheme.textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  '${filtered.length} Riders',
                                  style: const TextStyle(
                                    color: AppTheme.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),

                            if (filtered.isEmpty)
                              GlassContainer(
                                borderRadius: 16,
                                padding: const EdgeInsets.all(28),
                                child: const Center(
                                  child: Text(
                                    'No delivery partners match the current filter.',
                                    style: TextStyle(
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ),
                              )
                            else
                              ResponsiveGrid(
                                maxColumns: 3,
                                children: filtered.map((partner) {
                                  final isFree = partner.isFree;
                                  final statusLabel = partner.settlementBlocked
                                      ? 'SETTLEMENT DUE'
                                      : (isFree
                                            ? 'FREE'
                                            : (partner.activeOrderCount > 0
                                                  ? '${partner.activeOrderCount} ACTIVE'
                                                  : (partner.active &&
                                                            partner.available
                                                        ? 'ONLINE'
                                                        : 'OFFLINE')));
                                  return GlassContainer(
                                    borderRadius: 14,
                                    padding: const EdgeInsets.all(14),
                                    borderColor: isFree
                                        ? AppTheme.successText.withValues(
                                            alpha: 0.4,
                                          )
                                        : (partner.activeOrderCount > 0
                                              ? AppTheme.warningText.withValues(
                                                  alpha: 0.35,
                                                )
                                              : AppTheme.borderLight),
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (ctx) =>
                                              RiderDetailHistoryScreen(
                                                partnerId: partner.id,
                                                phone: partner.phone,
                                                initialPartner: partner,
                                              ),
                                        ),
                                      ).then((_) => _loadPartners());
                                    },
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            CircleAvatar(
                                              radius: 20,
                                              backgroundColor: isFree
                                                  ? AppTheme.successBg
                                                  : AppTheme.surfaceElevated,
                                              child: Icon(
                                                Icons.two_wheeler,
                                                color: isFree
                                                    ? AppTheme.successText
                                                    : AppTheme.secondaryAccent,
                                                size: 20,
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    partner.name,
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
                                                  Text(
                                                    '${partner.phone} \u2022 ${partner.cityName}',
                                                    style: const TextStyle(
                                                      color: AppTheme
                                                          .textSecondary,
                                                      fontSize: 11,
                                                    ),
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 7,
                                                    vertical: 3,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: partner.settlementBlocked
                                                    ? AppTheme.errorBg
                                                    : (isFree
                                                          ? AppTheme.successBg
                                                          : (partner.activeOrderCount >
                                                                    0
                                                                ? AppTheme
                                                                      .warningBg
                                                                : AppTheme
                                                                      .surfaceElevated)),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                statusLabel,
                                                style: TextStyle(
                                                  color:
                                                      partner.settlementBlocked
                                                      ? AppTheme.errorText
                                                      : (isFree
                                                            ? AppTheme
                                                                  .successText
                                                            : (partner.activeOrderCount >
                                                                      0
                                                                  ? AppTheme
                                                                        .warningText
                                                                  : AppTheme
                                                                        .textSecondary)),
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 6,
                                          children: [
                                            _tagChip(
                                              Icons.local_shipping,
                                              '${partner.totalDeliveries} Deliv',
                                              AppTheme.infoText,
                                            ),
                                            _tagChip(
                                              Icons.star,
                                              partner.ratingCount > 0
                                                  ? '${partner.rating.toStringAsFixed(1)} (${partner.ratingCount})'
                                                  : partner.rating
                                                        .toStringAsFixed(1),
                                              AppTheme.warningText,
                                            ),
                                            if (partner
                                                .vehicleNumber
                                                .isNotEmpty)
                                              _tagChip(
                                                Icons.confirmation_number,
                                                partner.vehicleNumber,
                                                AppTheme.textSecondary,
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    'UPI: ${partner.upiId?.isNotEmpty == true ? partner.upiId : 'Not set'}',
                                                    style: const TextStyle(
                                                      color: AppTheme
                                                          .textSecondary,
                                                      fontSize: 10,
                                                    ),
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                  Text(
                                                    'Collected ₹${partner.collectionBalance.toStringAsFixed(2)} • ${partner.settlementStatus.replaceAll('_', ' ')}',
                                                    style: TextStyle(
                                                      color:
                                                          partner
                                                              .settlementBlocked
                                                          ? AppTheme.errorText
                                                          : AppTheme
                                                                .textSecondary,
                                                      fontSize: 10,
                                                      fontWeight:
                                                          partner
                                                              .settlementBlocked
                                                          ? FontWeight.bold
                                                          : FontWeight.normal,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            if (partner.collectionBalance > 0)
                                              TextButton.icon(
                                                onPressed: () =>
                                                    _recordCollectionSettlement(
                                                      partner,
                                                    ),
                                                icon: const Icon(
                                                  Icons.payments_outlined,
                                                  size: 14,
                                                ),
                                                label: const Text(
                                                  'Settle',
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                        const Divider(height: 16),
                                        Wrap(
                                          alignment: WrapAlignment.spaceBetween,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          spacing: 8,
                                          children: [
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Text(
                                                  'Active',
                                                  style: TextStyle(
                                                    color:
                                                        AppTheme.textSecondary,
                                                    fontSize: 11,
                                                  ),
                                                ),
                                                Switch(
                                                  value: partner.active,
                                                  activeThumbColor:
                                                      AppTheme.successText,
                                                  onChanged:
                                                      partner.settlementBlocked
                                                      ? null
                                                      : (v) =>
                                                            _togglePartnerStatus(
                                                              partner,
                                                              newActive: v,
                                                            ),
                                                ),
                                              ],
                                            ),
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Text(
                                                  'Online',
                                                  style: TextStyle(
                                                    color:
                                                        AppTheme.textSecondary,
                                                    fontSize: 11,
                                                  ),
                                                ),
                                                Switch(
                                                  value: partner.available,
                                                  activeThumbColor:
                                                      AppTheme.successText,
                                                  onChanged:
                                                      partner.active &&
                                                          !partner
                                                              .settlementBlocked
                                                      ? (v) =>
                                                            _togglePartnerStatus(
                                                              partner,
                                                              newAvailable: v,
                                                            )
                                                      : null,
                                                ),
                                              ],
                                            ),
                                            IconButton(
                                              icon: const Icon(
                                                Icons.delete_outline,
                                                color: AppTheme.errorText,
                                                size: 18,
                                              ),
                                              onPressed: () =>
                                                  _deletePartner(partner),
                                              tooltip: 'Delete Rider',
                                            ),
                                          ],
                                        ),
                                        const Row(
                                          children: [
                                            Icon(
                                              Icons.bar_chart,
                                              size: 13,
                                              color: AppTheme.secondaryAccent,
                                            ),
                                            SizedBox(width: 5),
                                            Expanded(
                                              child: Text(
                                                'Tap to view Delivery KPIs & Payout Due',
                                                style: TextStyle(
                                                  color:
                                                      AppTheme.secondaryAccent,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            Icon(
                                              Icons.chevron_right,
                                              size: 16,
                                              color: AppTheme.secondaryAccent,
                                            ),
                                          ],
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
      ),
    );
  }

  Widget _tagChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppTheme.borderLight),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.embedded) {
      return _buildBody();
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('DELIVERY PARTNERS'),
        backgroundColor: AppTheme.surfaceColor,
        foregroundColor: AppTheme.textPrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.textPrimary),
            onPressed: _loadPartners,
            tooltip: 'Refresh Riders',
          ),
          Padding(
            padding: const EdgeInsets.only(right: 6, top: 8, bottom: 8),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.successText,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (ctx) => const RiderHisabScreen()),
                ).then((_) => _loadPartners());
              },
              icon: const Icon(Icons.payments, size: 15),
              label: const Text(
                'Rider Hisab',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 10, top: 8, bottom: 8),
            child: ElevatedButton.icon(
              onPressed: _showAddPartnerDialog,
              icon: const Icon(Icons.add, size: 15),
              label: const Text(
                'Add Rider',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }
}
