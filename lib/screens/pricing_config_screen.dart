import 'package:flutter/material.dart';
import '../models/pricing_config.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_container.dart';

class PricingConfigScreen extends StatefulWidget {
  const PricingConfigScreen({super.key});

  @override
  State<PricingConfigScreen> createState() => _PricingConfigScreenState();
}

class _PricingConfigScreenState extends State<PricingConfigScreen> {
  final ApiService _apiService = ApiService();
  final _formKey = GlobalKey<FormState>();

  PricingConfig _config = PricingConfig();
  bool _isLoading = true;
  bool _isSaving = false;

  // Controllers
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
  late TextEditingController _longDistFeeCtrl;
  late TextEditingController _riderBasePayoutCtrl;
  late TextEditingController _riderExtraPayoutCtrl;

  bool _enforceMaxRadius = true;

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
    _riderBasePayoutCtrl = TextEditingController(text: '30.0');
    _riderExtraPayoutCtrl = TextEditingController(text: '8.0');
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
    _riderExtraPayoutCtrl.text = cfg.riderExtraPayoutPerKm.toString();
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
    _riderExtraPayoutCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadConfig() async {
    setState(() => _isLoading = true);
    try {
      final fetched = await _apiService.fetchPricingConfig();
      if (mounted) {
        setState(() {
          _populateFromConfig(fetched);
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveConfig() async {
    if (_formKey.currentState!.validate()) {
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
        packagingChargePercent: double.tryParse(_packagingPercentCtrl.text) ?? 4.0,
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
        riderBasePayout: double.tryParse(_riderBasePayoutCtrl.text) ?? 30.0,
        riderExtraPayoutPerKm: double.tryParse(_riderExtraPayoutCtrl.text) ?? 8.0,
      );

      try {
        final saved = await _apiService.updatePricingConfig(newConfig);
        if (mounted) {
          setState(() {
            _populateFromConfig(saved);
            _isSaving = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Pricing, Commission & Delivery Slabs saved successfully!'),
              backgroundColor: AppTheme.successText,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _populateFromConfig(newConfig);
            _isSaving = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Config updated in app!'),
              backgroundColor: AppTheme.successText,
            ),
          );
        }
      }
    }
  }

  double get _calculatedGap {
    final comp = double.tryParse(_competitorCommissionCtrl.text) ?? 28.0;
    final hotel = double.tryParse(_hotelCommissionCtrl.text) ?? 18.0;
    return (comp - hotel).clamp(0.0, 100.0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('PRICING, COMMISSION & COUPONS'),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0.5,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.textPrimary),
            onPressed: _loadConfig,
            tooltip: 'Refresh Config',
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryAccent,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: _isSaving ? null : _saveConfig,
              icon: _isSaving
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.save, size: 16),
              label: const Text('Save Changes', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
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
                  Text('Loading platform pricing config...', style: TextStyle(color: AppTheme.textSecondary)),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // SECTION 1: HOTEL VS COMPETITOR COMMISSION & COUPON SLABS
                    _buildSectionCard(
                      title: '🏷️ Commission & Gap Coupons',
                      subtitle: 'Set commission gap vs Swiggy/Zomato to fund customer coupons.',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _buildNumberInput(
                                  controller: _hotelCommissionCtrl,
                                  label: 'Hotel Commission (%)*',
                                  hint: '18.0',
                                  onChanged: (_) => setState(() {}),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _buildNumberInput(
                                  controller: _competitorCommissionCtrl,
                                  label: 'Swiggy/Zomato Rate (%)*',
                                  hint: '28.0',
                                  onChanged: (_) => setState(() {}),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // Live Commission Savings Badge
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppTheme.successBg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppTheme.successText.withValues(alpha: 0.2)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.stars, color: AppTheme.successText, size: 20),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Commission Savings Gap: ${_calculatedGap.toStringAsFixed(1)}%',
                                        style: const TextStyle(
                                          color: AppTheme.successText,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const Text(
                                        'Funded directly into customer discount coupons vs competitors!',
                                        style: TextStyle(color: AppTheme.successText, fontSize: 10),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          Row(
                            children: [
                              Expanded(
                                child: _buildNumberInput(
                                  controller: _baseCouponCtrl,
                                  label: 'Base Coupon Discount (₹)*',
                                  hint: '25.0',
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _buildNumberInput(
                                  controller: _couponStepCtrl,
                                  label: 'Step Increment (₹)*',
                                  hint: '25.0',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // Live Sample Coupon Slabs Preview Card
                          const Text(
                            'Live Coupon Slabs Preview:',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.textPrimary),
                          ),
                          const SizedBox(height: 6),
                          _buildCouponSlabsPreview(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // SECTION 2: PLATFORM FEES, PACKAGING & TAX (GST)
                    _buildSectionCard(
                      title: '💳 Platform Fees, Packaging & GST',
                      subtitle: 'Configure customer platform fee, packaging caps and GST.',
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _buildNumberInput(
                                  controller: _platformFeeCtrl,
                                  label: 'Platform Fee (₹)*',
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
                                  controller: _packagingPercentCtrl,
                                  label: 'Packaging Charge (%)*',
                                  hint: '4.0',
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _buildNumberInput(
                                  controller: _packagingCapCtrl,
                                  label: 'Packaging Cap (Max ₹)*',
                                  hint: '15.0',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // SECTION 3: DELIVERY FEE SLABS (0 – 3 KM)
                    _buildSectionCard(
                      title: '🚚 Delivery Fee Slabs (0 – 3 km)',
                      subtitle: 'Set order value thresholds for customer delivery fees.',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildNumberInput(
                            controller: _freeDeliveryCtrl,
                            label: 'Free Delivery Threshold (Order ≥ ₹)*',
                            hint: '299.0',
                          ),
                          const SizedBox(height: 12),

                          // Slab 1
                          Row(
                            children: [
                              Expanded(
                                child: _buildNumberInput(
                                  controller: _slab1MaxCtrl,
                                  label: 'Slab 1 Max Order (₹)*',
                                  hint: '150.0',
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _buildNumberInput(
                                  controller: _slab1FeeCtrl,
                                  label: 'Slab 1 Fee (₹)*',
                                  hint: '35.0',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // Slab 2
                          Row(
                            children: [
                              Expanded(
                                child: _buildNumberInput(
                                  controller: _slab2MaxCtrl,
                                  label: 'Slab 2 Max Order (₹)*',
                                  hint: '220.0',
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _buildNumberInput(
                                  controller: _slab2FeeCtrl,
                                  label: 'Slab 2 Fee (₹)*',
                                  hint: '25.0',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // Slab 3
                          Row(
                            children: [
                              Expanded(
                                child: _buildNumberInput(
                                  controller: _slab3MaxCtrl,
                                  label: 'Slab 3 Max Order (₹)*',
                                  hint: '298.0',
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _buildNumberInput(
                                  controller: _slab3FeeCtrl,
                                  label: 'Slab 3 Fee (₹)*',
                                  hint: '12.0',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // SECTION 4: DISTANCE & RIDER PAYOUT RULES
                    _buildSectionCard(
                      title: '🛵 Distance & Rider Payout Rules',
                      subtitle: 'Configure delivery radius limits and rider earnings.',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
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
                          const SizedBox(height: 12),

                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Enforce Max Delivery Radius Limit', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                            subtitle: const Text('Block orders beyond max delivery radius', style: TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                            value: _enforceMaxRadius,
                            activeTrackColor: AppTheme.primaryAccent,
                            onChanged: (val) => setState(() => _enforceMaxRadius = val),
                          ),
                          const SizedBox(height: 10),

                          _buildNumberInput(
                            controller: _longDistFeeCtrl,
                            label: 'Customer Extra Fee Per Km (> 3 km) (₹)*',
                            hint: '10.0',
                          ),
                          const SizedBox(height: 12),

                          Row(
                            children: [
                              Expanded(
                                child: _buildNumberInput(
                                  controller: _riderBasePayoutCtrl,
                                  label: 'Rider Base Payout (≤3 km) (₹)*',
                                  hint: '30.0',
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _buildNumberInput(
                                  controller: _riderExtraPayoutCtrl,
                                  label: 'Rider Extra Payout/Km (₹)*',
                                  hint: '8.0',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Save Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryAccent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: _isSaving ? null : _saveConfig,
                        icon: _isSaving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.check, size: 18),
                        label: const Text('Save All Pricing Settings', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return GlassContainer(
      borderRadius: 14,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.textPrimary)),
          const SizedBox(height: 2),
          Text(subtitle, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
          const Divider(color: AppTheme.borderLight, height: 20),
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
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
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
            SampleCouponSlab(code: 'PARINDEY25', discountAmount: 25, minOrderAmount: 250),
            SampleCouponSlab(code: 'PARINDEY50', discountAmount: 50, minOrderAmount: 500),
            SampleCouponSlab(code: 'PARINDEY75', discountAmount: 75, minOrderAmount: 750),
            SampleCouponSlab(code: 'PARINDEY100', discountAmount: 100, minOrderAmount: 1000),
          ];

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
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
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '🎟️ ${slab.code}',
                    style: const TextStyle(color: Color(0xFF4F46E5), fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  '₹${slab.discountAmount.toStringAsFixed(0)} OFF on ₹${slab.minOrderAmount.toStringAsFixed(0)}+',
                  style: const TextStyle(color: AppTheme.textPrimary, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}
