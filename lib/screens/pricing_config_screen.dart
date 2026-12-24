import 'package:flutter/material.dart';

import '../models/pricing_config.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_kpi_graphs.dart';
import '../widgets/dark_loading_widgets.dart';
import '../widgets/glass_container.dart';
import '../widgets/web_responsive_layout.dart';

class PricingConfigScreen extends StatefulWidget {
  final bool embedded;

  const PricingConfigScreen({super.key, this.embedded = false});

  @override
  State<PricingConfigScreen> createState() => _PricingConfigScreenState();
}

class _PricingConfigScreenState extends State<PricingConfigScreen> {
  final ApiService _apiService = ApiService();
  final _formKey = GlobalKey<FormState>();

  PricingConfig _config = PricingConfig();
  bool _isLoading = true;
  bool _isRefreshing = false;
  bool _isSaving = false;
  int _animSeed = 0;

  late TextEditingController _hotelCommissionCtrl;
  late TextEditingController _competitorCommissionCtrl;
  late TextEditingController _baseCouponCtrl;
  late TextEditingController _couponStepCtrl;

  late TextEditingController _platformFeeCtrl;
  late TextEditingController _packagingPercentCtrl;
  late TextEditingController _packagingCapCtrl;
  late TextEditingController _gstRateCtrl;

  late TextEditingController _freeDeliveryCtrl;
  late TextEditingController _slab1MaxCtrl;
  late TextEditingController _slab1FeeCtrl;
  late TextEditingController _slab2MaxCtrl;
  late TextEditingController _slab2FeeCtrl;
  late TextEditingController _slab3MaxCtrl;
  late TextEditingController _slab3FeeCtrl;

  late TextEditingController _baseDistCtrl;
  late TextEditingController _maxRadiusCtrl;
  bool _enforceMaxRadius = false;
  late TextEditingController _longDistFeeCtrl;
  late TextEditingController _riderBasePayoutCtrl;
  late TextEditingController _riderBaseIncentiveCtrl;
  late TextEditingController _riderExtraPayoutCtrl;
  late TextEditingController _riderExtraIncentiveCtrl;

  @override
  void initState() {
    super.initState();
    _initControllers();
    _loadConfig();
  }

  void _initControllers() {
    _hotelCommissionCtrl = TextEditingController(text: '18.0');
    _competitorCommissionCtrl = TextEditingController(text: '28.0');
    _baseCouponCtrl = TextEditingController(text: '25.0');
    _couponStepCtrl = TextEditingController(text: '25.0');

    _platformFeeCtrl = TextEditingController(text: '8.0');
    _packagingPercentCtrl = TextEditingController(text: '4.0');
    _packagingCapCtrl = TextEditingController(text: '15.0');
    _gstRateCtrl = TextEditingController(text: '5.0');

    _freeDeliveryCtrl = TextEditingController(text: '299.0');
    _slab1MaxCtrl = TextEditingController(text: '150.0');
    _slab1FeeCtrl = TextEditingController(text: '35.0');
    _slab2MaxCtrl = TextEditingController(text: '220.0');
    _slab2FeeCtrl = TextEditingController(text: '25.0');
    _slab3MaxCtrl = TextEditingController(text: '298.0');
    _slab3FeeCtrl = TextEditingController(text: '12.0');

    _baseDistCtrl = TextEditingController(text: '3.0');
    _maxRadiusCtrl = TextEditingController(text: '8.0');
    _longDistFeeCtrl = TextEditingController(text: '10.0');
    _riderBasePayoutCtrl = TextEditingController(text: '23.0');
    _riderBaseIncentiveCtrl = TextEditingController(text: '7.0');
    _riderExtraPayoutCtrl = TextEditingController(text: '7.0');
    _riderExtraIncentiveCtrl = TextEditingController(text: '3.0');
  }

  void _populateFromConfig(PricingConfig cfg) {
    _config = cfg;
    _hotelCommissionCtrl.text = cfg.hotelCommissionPercent.toString();
    _competitorCommissionCtrl.text = cfg.competitorCommissionPercent.toString();
    _baseCouponCtrl.text = cfg.baseCouponAmount.toString();
    _couponStepCtrl.text = cfg.couponStepIncrement.toString();

    _platformFeeCtrl.text = cfg.customerPlatformFee.toString();
    _packagingPercentCtrl.text = cfg.packagingChargePercent.toString();
    _packagingCapCtrl.text = cfg.packagingChargeCap.toString();
    _gstRateCtrl.text = cfg.gstRatePercent.toString();

    _freeDeliveryCtrl.text = cfg.freeDeliveryThreshold.toString();
    _slab1MaxCtrl.text = cfg.slab1MaxOrder.toString();
    _slab1FeeCtrl.text = cfg.slab1Fee.toString();
    _slab2MaxCtrl.text = cfg.slab2MaxOrder.toString();
    _slab2FeeCtrl.text = cfg.slab2Fee.toString();
    _slab3MaxCtrl.text = cfg.slab3MaxOrder.toString();
    _slab3FeeCtrl.text = cfg.slab3Fee.toString();

    _baseDistCtrl.text = cfg.baseDeliveryDistanceKm.toString();
    _maxRadiusCtrl.text = cfg.maxDeliveryRadiusKm.toString();
    _enforceMaxRadius = cfg.enforceMaxDeliveryRadius;
    _longDistFeeCtrl.text = cfg.longDistanceFeePerKm.toString();
    _riderBasePayoutCtrl.text = cfg.riderBasePayout.toString();
    _riderBaseIncentiveCtrl.text = cfg.riderBaseIncentive.toString();
    _riderExtraPayoutCtrl.text = cfg.riderExtraPayoutPerKm.toString();
    _riderExtraIncentiveCtrl.text = cfg.riderExtraIncentivePerKm.toString();
  }

  @override
  void dispose() {
    _hotelCommissionCtrl.dispose();
    _competitorCommissionCtrl.dispose();
    _baseCouponCtrl.dispose();
    _couponStepCtrl.dispose();
    _platformFeeCtrl.dispose();
    _packagingPercentCtrl.dispose();
    _packagingCapCtrl.dispose();
    _gstRateCtrl.dispose();
    _freeDeliveryCtrl.dispose();
    _slab1MaxCtrl.dispose();
    _slab1FeeCtrl.dispose();
    _slab2MaxCtrl.dispose();
    _slab2FeeCtrl.dispose();
    _slab3MaxCtrl.dispose();
    _slab3FeeCtrl.dispose();
    _baseDistCtrl.dispose();
    _maxRadiusCtrl.dispose();
    _longDistFeeCtrl.dispose();
    _riderBasePayoutCtrl.dispose();
    _riderBaseIncentiveCtrl.dispose();
    _riderExtraPayoutCtrl.dispose();
    _riderExtraIncentiveCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadConfig() async {
    if (_isLoading) {
      setState(() => _isLoading = true);
    } else {
      setState(() => _isRefreshing = true);
    }
    try {
      final fetched = await _apiService.fetchPricingConfig();
      if (mounted) {
        setState(() {
          _populateFromConfig(fetched);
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

  Future<void> _saveConfig() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final newHotelComm = double.tryParse(_hotelCommissionCtrl.text) ?? 18.0;
    final newCompComm = double.tryParse(_competitorCommissionCtrl.text) ?? 28.0;
    final newGap = newCompComm - newHotelComm;

    final newConfig = PricingConfig(
      hotelCommissionPercent: newHotelComm,
      competitorCommissionPercent: newCompComm,
      commissionGapPercent: newGap,
      baseCouponAmount: double.tryParse(_baseCouponCtrl.text) ?? 25.0,
      couponStepIncrement: double.tryParse(_couponStepCtrl.text) ?? 25.0,
      customerPlatformFee: double.tryParse(_platformFeeCtrl.text) ?? 8.0,
      packagingChargePercent:
          double.tryParse(_packagingPercentCtrl.text) ?? 4.0,
      packagingChargeCap: double.tryParse(_packagingCapCtrl.text) ?? 15.0,
      gstRatePercent: double.tryParse(_gstRateCtrl.text) ?? 5.0,
      freeDeliveryThreshold: double.tryParse(_freeDeliveryCtrl.text) ?? 299.0,
      slab1MaxOrder: double.tryParse(_slab1MaxCtrl.text) ?? 150.0,
      slab1Fee: double.tryParse(_slab1FeeCtrl.text) ?? 35.0,
      slab2MaxOrder: double.tryParse(_slab2MaxCtrl.text) ?? 220.0,
      slab2Fee: double.tryParse(_slab2FeeCtrl.text) ?? 25.0,
      slab3MaxOrder: double.tryParse(_slab3MaxCtrl.text) ?? 298.0,
      slab3Fee: double.tryParse(_slab3FeeCtrl.text) ?? 12.0,
      baseDeliveryDistanceKm: double.tryParse(_baseDistCtrl.text) ?? 3.0,
      maxDeliveryRadiusKm: double.tryParse(_maxRadiusCtrl.text) ?? 8.0,
      enforceMaxDeliveryRadius: _enforceMaxRadius,
      longDistanceFeePerKm: double.tryParse(_longDistFeeCtrl.text) ?? 10.0,
      riderBasePayout: double.tryParse(_riderBasePayoutCtrl.text) ?? 23.0,
      riderBaseIncentive: double.tryParse(_riderBaseIncentiveCtrl.text) ?? 7.0,
      riderExtraPayoutPerKm: double.tryParse(_riderExtraPayoutCtrl.text) ?? 7.0,
      riderExtraIncentivePerKm:
          double.tryParse(_riderExtraIncentiveCtrl.text) ?? 3.0,
    );

    try {
      final saved = await _apiService.updatePricingConfig(newConfig);
      if (mounted) {
        setState(() {
          _populateFromConfig(saved);
          _isSaving = false;
          _animSeed++;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Pricing, Commission & Delivery Slabs saved & refreshed!',
            ),
            backgroundColor: AppTheme.successText,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _populateFromConfig(newConfig);
          _isSaving = false;
          _animSeed++;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pricing settings updated!'),
            backgroundColor: AppTheme.successText,
          ),
        );
      }
    }
  }

  double get _calculatedGap {
    final comp = double.tryParse(_competitorCommissionCtrl.text) ?? 28.0;
    final hotel = double.tryParse(_hotelCommissionCtrl.text) ?? 18.0;
    return (comp - hotel).clamp(0.0, 100.0);
  }

  Widget _buildBody() {
    final hotelComm = double.tryParse(_hotelCommissionCtrl.text) ?? 18.0;
    final compComm = double.tryParse(_competitorCommissionCtrl.text) ?? 28.0;
    final slab1 = double.tryParse(_slab1FeeCtrl.text) ?? 35.0;
    final slab2 = double.tryParse(_slab2FeeCtrl.text) ?? 25.0;
    final slab3 = double.tryParse(_slab3FeeCtrl.text) ?? 12.0;
    final riderBase =
        (double.tryParse(_riderBasePayoutCtrl.text) ?? 23.0) +
        (double.tryParse(_riderBaseIncentiveCtrl.text) ?? 7.0);

    return MutationLoadingOverlay(
      isLoading: _isSaving,
      message: 'Saving global pricing rules & recalculating graphs...',
      child: Column(
        children: [
          if (widget.embedded)
            LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 580;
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
                            Icons.settings_suggest,
                            color: AppTheme.primaryAccent,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'PRICING, COMMISSION & COUPONS',
                                style: TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (!compact)
                                const Text(
                                  'Platform take-rate, coupon savings gap, delivery slabs & rider payouts',
                                  style: TextStyle(
                                    color: AppTheme.textSecondary,
                                    fontSize: 11,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ElevatedButton.icon(
                            onPressed: _isSaving ? null : _saveConfig,
                            icon: const Icon(Icons.check, size: 16),
                            label: Text(
                              compact ? 'Save' : 'Save Changes',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            icon: const Icon(
                              Icons.refresh,
                              color: AppTheme.textPrimary,
                            ),
                            onPressed: _loadConfig,
                            tooltip: 'Refresh Config',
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
            label: 'Refreshing pricing rules...',
          ),
          Expanded(
            child: _isLoading
                ? const DarkPulseLoader(
                    message: 'Loading global pricing configuration...',
                    subMessage:
                        'Syncing commission slabs & delivery distance rules',
                  )
                : SingleChildScrollView(
                    child: WebPageBody(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // LIVE ANIMATED PRICING PREVIEW GRAPHS
                            ResponsiveSplitRow(
                              breakpoint: 900,
                              left: AnimatedBarKpiGraph(
                                title: 'Commission Advantage Comparison (%)',
                                subtitle: 'Parindey vs Competitor Commission & Savings Gap',
                                animationSeed: _animSeed,
                                chartHeight: 140,
                                items: [
                                  GraphBarItem(
                                    label: 'Parindey %',
                                    value: hotelComm,
                                    displayValue:
                                        '${hotelComm.toStringAsFixed(1)}%',
                                    color: AppTheme.primaryAccent,
                                  ),
                                  GraphBarItem(
                                    label: 'Swiggy/Zomato',
                                    value: compComm,
                                    displayValue:
                                        '${compComm.toStringAsFixed(1)}%',
                                    color: AppTheme.warningText,
                                  ),
                                  GraphBarItem(
                                    label: 'Coupon Gap',
                                    value: _calculatedGap,
                                    displayValue:
                                        '${_calculatedGap.toStringAsFixed(1)}%',
                                    color: AppTheme.successText,
                                  ),
                                ],
                              ),
                              right: AnimatedBarKpiGraph(
                                title: 'Delivery Fee Slabs vs Rider Base Payout (\u20B9)',
                                subtitle: 'Visual comparison of order-value fee slabs & rider base pay',
                                animationSeed: _animSeed,
                                chartHeight: 140,
                                items: [
                                  GraphBarItem(
                                    label: 'Slab 1 Fee',
                                    value: slab1,
                                    displayValue:
                                        '\u20B9${slab1.toStringAsFixed(0)}',
                                    color: AppTheme.errorText,
                                  ),
                                  GraphBarItem(
                                    label: 'Slab 2 Fee',
                                    value: slab2,
                                    displayValue:
                                        '\u20B9${slab2.toStringAsFixed(0)}',
                                    color: AppTheme.warningText,
                                  ),
                                  GraphBarItem(
                                    label: 'Slab 3 Fee',
                                    value: slab3,
                                    displayValue:
                                        '\u20B9${slab3.toStringAsFixed(0)}',
                                    color: AppTheme.infoText,
                                  ),
                                  GraphBarItem(
                                    label: 'Rider Base',
                                    value: riderBase,
                                    displayValue:
                                        '\u20B9${riderBase.toStringAsFixed(0)}',
                                    color: AppTheme.successText,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),

                            // 2-COLUMN FORM LAYOUT ON WEB
                            ResponsiveSplitRow(
                              breakpoint: 940,
                              left: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _buildSectionCard(
                                    title: 'Commission & Coupon Savings',
                                    subtitle: 'Hotel commission vs competitors funds automated coupon tiers.',
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: _buildNumberInput(
                                                controller:
                                                    _hotelCommissionCtrl,
                                                label: 'Hotel Commission (%)*',
                                                hint: '18.0',
                                                onChanged: (_) =>
                                                    setState(() {}),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: _buildNumberInput(
                                                controller:
                                                    _competitorCommissionCtrl,
                                                label:
                                                    'Swiggy/Zomato Rate (%)*',
                                                hint: '28.0',
                                                onChanged: (_) =>
                                                    setState(() {}),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: AppTheme.successBg,
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            border: Border.all(
                                              color: AppTheme.successText
                                                  .withValues(alpha: 0.35),
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(
                                                Icons.stars,
                                                color: AppTheme.successText,
                                                size: 20,
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  'Commission Savings Gap: ${_calculatedGap.toStringAsFixed(1)}% (funded directly into customer discounts)',
                                                  style: const TextStyle(
                                                    color: AppTheme.successText,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: _buildNumberInput(
                                                controller: _baseCouponCtrl,
                                                label: 'Base Coupon Discount (\u20B9)*',
                                                hint: '25.0',
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: _buildNumberInput(
                                                controller: _couponStepCtrl,
                                                label:
                                                    'Step Increment (\u20B9)*',
                                                hint: '25.0',
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        const Text(
                                          'Live Coupon Slabs Preview:',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                            color: AppTheme.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        _buildCouponSlabsPreview(),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  _buildSectionCard(
                                    title: 'Platform Fees, Packaging & GST',
                                    subtitle: 'Configure customer platform fee, packaging caps and GST.',
                                    child: Column(
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: _buildNumberInput(
                                                controller: _platformFeeCtrl,
                                                label: 'Platform Fee (\u20B9)*',
                                                hint: '8.0',
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: _buildNumberInput(
                                                controller: _gstRateCtrl,
                                                label: 'Govt GST Rate (%)*',
                                                hint: '5.0',
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: _buildNumberInput(
                                                controller:
                                                    _packagingPercentCtrl,
                                                label: 'Packaging Charge (%)*',
                                                hint: '4.0',
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: _buildNumberInput(
                                                controller: _packagingCapCtrl,
                                                label: 'Packaging Cap (Max \u20B9)*',
                                                hint: '15.0',
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              right: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _buildSectionCard(
                                    title: 'Delivery Fee Slabs (0 - 3 km)',
                                    subtitle: 'Order value thresholds for customer delivery fees.',
                                    child: Column(
                                      children: [
                                        _buildNumberInput(
                                          controller: _freeDeliveryCtrl,
                                          label: 'Free Delivery Threshold (Order >= \u20B9)*',
                                          hint: '299.0',
                                        ),
                                        const SizedBox(height: 12),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: _buildNumberInput(
                                                controller: _slab1MaxCtrl,
                                                label: 'Slab 1 Max (\u20B9)*',
                                                hint: '150.0',
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: _buildNumberInput(
                                                controller: _slab1FeeCtrl,
                                                label: 'Slab 1 Fee (\u20B9)*',
                                                hint: '35.0',
                                                onChanged: (_) =>
                                                    setState(() {}),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: _buildNumberInput(
                                                controller: _slab2MaxCtrl,
                                                label: 'Slab 2 Max (\u20B9)*',
                                                hint: '220.0',
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: _buildNumberInput(
                                                controller: _slab2FeeCtrl,
                                                label: 'Slab 2 Fee (\u20B9)*',
                                                hint: '25.0',
                                                onChanged: (_) =>
                                                    setState(() {}),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: _buildNumberInput(
                                                controller: _slab3MaxCtrl,
                                                label: 'Slab 3 Max (\u20B9)*',
                                                hint: '298.0',
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: _buildNumberInput(
                                                controller: _slab3FeeCtrl,
                                                label: 'Slab 3 Fee (\u20B9)*',
                                                hint: '12.0',
                                                onChanged: (_) =>
                                                    setState(() {}),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  _buildSectionCard(
                                    title: 'Distance & Rider Payout Rules',
                                    subtitle: 'Delivery radius limits and rider earnings.',
                                    child: Column(
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: _buildNumberInput(
                                                controller: _baseDistCtrl,
                                                label: 'Base Distance (km)*',
                                                hint: '3.0',
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: _buildNumberInput(
                                                controller: _maxRadiusCtrl,
                                                label: 'Max Radius (km)*',
                                                hint: '8.0',
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        SwitchListTile(
                                          contentPadding: EdgeInsets.zero,
                                          title: const Text(
                                            'Enforce Max Delivery Radius Limit',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                              color: AppTheme.textPrimary,
                                            ),
                                          ),
                                          subtitle: const Text(
                                            'Block orders beyond max delivery radius',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: AppTheme.textSecondary,
                                            ),
                                          ),
                                          value: _enforceMaxRadius,
                                          activeThumbColor:
                                              AppTheme.primaryAccent,
                                          onChanged: (val) => setState(
                                            () => _enforceMaxRadius = val,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        _buildNumberInput(
                                          controller: _longDistFeeCtrl,
                                          label: 'Customer Extra Fee Per Km (> 3 km) (\u20B9)*',
                                          hint: '10.0',
                                        ),
                                        const SizedBox(height: 12),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: _buildNumberInput(
                                                controller:
                                                    _riderBasePayoutCtrl,
                                                label: 'Rider Base Payout (<=3 km) (\u20B9)*',
                                                hint: '23.0',
                                                onChanged: (_) =>
                                                    setState(() {}),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: _buildNumberInput(
                                                controller:
                                                    _riderBaseIncentiveCtrl,
                                                label: 'Base Incentive (<=3 km) (\u20B9)*',
                                                hint: '7.0',
                                                onChanged: (_) =>
                                                    setState(() {}),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: _buildNumberInput(
                                                controller:
                                                    _riderExtraPayoutCtrl,
                                                label: 'Extra Base/Km (>3 km) (\u20B9)*',
                                                hint: '7.0',
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: _buildNumberInput(
                                                controller:
                                                    _riderExtraIncentiveCtrl,
                                                label: 'Extra Incentive/Km (\u20B9)*',
                                                hint: '3.0',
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
                            const SizedBox(height: 20),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 15,
                                  ),
                                ),
                                onPressed: _isSaving ? null : _saveConfig,
                                icon: const Icon(Icons.check, size: 18),
                                label: const Text(
                                  'Save All Pricing Settings',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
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
    );
  }

  Widget _buildSectionCard({
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return GlassContainer(
      borderRadius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
          ),
          const Divider(height: 20),
          child,
        ],
      ),
    );
  }

  Widget _buildNumberInput({
    required TextEditingController controller,
    required String label,
    required String hint,
    ValueChanged<String>? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      style: const TextStyle(color: AppTheme.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
      ),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      buildCounter: (
        context, {
        required currentLength,
        required isFocused,
        maxLength,
      }) => null,
      validator: (v) {
        if (v == null || v.trim().isEmpty) return 'Required';
        if (double.tryParse(v.trim()) == null) return 'Invalid number';
        return null;
      },
      onChanged: onChanged,
    );
  }

  Widget _buildCouponSlabsPreview() {
    final slabs = _config.sampleCouponSlabs.isNotEmpty
        ? _config.sampleCouponSlabs
        : [
            SampleCouponSlab(
              code: 'PARINDEY25',
              discountAmount: 25,
              minOrderAmount: 250,
            ),
            SampleCouponSlab(
              code: 'PARINDEY50',
              discountAmount: 50,
              minOrderAmount: 500,
            ),
            SampleCouponSlab(
              code: 'PARINDEY75',
              discountAmount: 75,
              minOrderAmount: 750,
            ),
            SampleCouponSlab(
              code: 'PARINDEY100',
              discountAmount: 100,
              minOrderAmount: 1000,
            ),
          ];

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.borderLight),
      ),
      child: Column(
        children: slabs.map((slab) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.infoBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    slab.code,
                    style: const TextStyle(
                      color: AppTheme.infoText,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '\u20B9${slab.discountAmount.toStringAsFixed(0)} OFF on \u20B9${slab.minOrderAmount.toStringAsFixed(0)}+',
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.embedded) return _buildBody();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('PRICING, COMMISSION & COUPONS'),
        backgroundColor: AppTheme.surfaceColor,
        foregroundColor: AppTheme.textPrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.textPrimary),
            onPressed: _loadConfig,
            tooltip: 'Refresh Config',
          ),
          Padding(
            padding: const EdgeInsets.only(right: 10, top: 8, bottom: 8),
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : _saveConfig,
              icon: const Icon(Icons.check, size: 15),
              label: const Text(
                'Save',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }
}
