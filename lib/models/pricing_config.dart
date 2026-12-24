class SampleCouponSlab {
  final String code;
  final double discountAmount;
  final double minOrderAmount;

  SampleCouponSlab({
    required this.code,
    required this.discountAmount,
    required this.minOrderAmount,
  });

  factory SampleCouponSlab.fromJson(Map<String, dynamic> json) {
    return SampleCouponSlab(
      code:
          json['code']?.toString() ??
          json['couponCode']?.toString() ??
          'PARINDEY',
      discountAmount:
          (json['discountAmount'] as num?)?.toDouble() ??
          (json['discount'] as num?)?.toDouble() ??
          25.0,
      minOrderAmount:
          (json['minOrderAmount'] as num?)?.toDouble() ??
          (json['minOrder'] as num?)?.toDouble() ??
          250.0,
    );
  }
}

class PricingConfig {
  final double hotelCommissionPercent;
  final double competitorCommissionPercent;
  final double commissionGapPercent;
  final double baseCouponAmount;
  final double couponStepIncrement;
  final List<SampleCouponSlab> sampleCouponSlabs;

  final double customerPlatformFee;
  final double packagingChargePercent;
  final double packagingChargeCap;
  final double gstRatePercent;

  final double freeDeliveryThreshold;
  final double slab1MaxOrder;
  final double slab1Fee;
  final double slab2MaxOrder;
  final double slab2Fee;
  final double slab3MaxOrder;
  final double slab3Fee;

  final double baseDeliveryDistanceKm;
  final double maxDeliveryRadiusKm;
  final bool enforceMaxDeliveryRadius;
  final double longDistanceFeePerKm;
  final double riderBasePayout;
  final double riderBaseIncentive;
  final double riderExtraPayoutPerKm;
  final double riderExtraIncentivePerKm;

  PricingConfig({
    this.hotelCommissionPercent = 18.0,
    this.competitorCommissionPercent = 28.0,
    this.commissionGapPercent = 10.0,
    this.baseCouponAmount = 25.0,
    this.couponStepIncrement = 25.0,
    this.sampleCouponSlabs = const [],
    this.customerPlatformFee = 8.0,
    this.packagingChargePercent = 4.0,
    this.packagingChargeCap = 15.0,
    this.gstRatePercent = 5.0,
    this.freeDeliveryThreshold = 299.0,
    this.slab1MaxOrder = 150.0,
    this.slab1Fee = 35.0,
    this.slab2MaxOrder = 220.0,
    this.slab2Fee = 25.0,
    this.slab3MaxOrder = 298.0,
    this.slab3Fee = 12.0,
    this.baseDeliveryDistanceKm = 3.0,
    this.maxDeliveryRadiusKm = 8.0,
    this.enforceMaxDeliveryRadius = true,
    this.longDistanceFeePerKm = 10.0,
    this.riderBasePayout = 23.0,
    this.riderBaseIncentive = 7.0,
    this.riderExtraPayoutPerKm = 7.0,
    this.riderExtraIncentivePerKm = 3.0,
  });

  factory PricingConfig.fromJson(Map<String, dynamic> json) {
    final comp =
        (json['competitorCommissionPercent'] as num?)?.toDouble() ?? 28.0;
    final hotel = (json['hotelCommissionPercent'] as num?)?.toDouble() ?? 18.0;
    final gap =
        (json['commissionGapPercent'] as num?)?.toDouble() ?? (comp - hotel);

    List<SampleCouponSlab> slabs = [];
    if (json['sampleCouponSlabs'] != null &&
        json['sampleCouponSlabs'] is List) {
      slabs = (json['sampleCouponSlabs'] as List)
          .map((i) => SampleCouponSlab.fromJson(i))
          .toList();
    } else {
      slabs = [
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
    }

    return PricingConfig(
      hotelCommissionPercent: hotel,
      competitorCommissionPercent: comp,
      commissionGapPercent: gap,
      baseCouponAmount: (json['baseCouponAmount'] as num?)?.toDouble() ?? 25.0,
      couponStepIncrement:
          (json['couponStepIncrement'] as num?)?.toDouble() ?? 25.0,
      sampleCouponSlabs: slabs,
      customerPlatformFee:
          (json['customerPlatformFee'] as num?)?.toDouble() ?? 8.0,
      packagingChargePercent:
          (json['packagingChargePercent'] as num?)?.toDouble() ?? 4.0,
      packagingChargeCap:
          (json['packagingChargeCap'] as num?)?.toDouble() ?? 15.0,
      gstRatePercent: (json['gstRatePercent'] as num?)?.toDouble() ?? 5.0,
      freeDeliveryThreshold:
          (json['freeDeliveryThreshold'] as num?)?.toDouble() ?? 299.0,
      slab1MaxOrder: (json['slab1MaxOrder'] as num?)?.toDouble() ?? 150.0,
      slab1Fee: (json['slab1Fee'] as num?)?.toDouble() ?? 35.0,
      slab2MaxOrder: (json['slab2MaxOrder'] as num?)?.toDouble() ?? 220.0,
      slab2Fee: (json['slab2Fee'] as num?)?.toDouble() ?? 25.0,
      slab3MaxOrder: (json['slab3MaxOrder'] as num?)?.toDouble() ?? 298.0,
      slab3Fee: (json['slab3Fee'] as num?)?.toDouble() ?? 12.0,
      baseDeliveryDistanceKm:
          (json['baseDeliveryDistanceKm'] as num?)?.toDouble() ?? 3.0,
      maxDeliveryRadiusKm:
          (json['maxDeliveryRadiusKm'] as num?)?.toDouble() ?? 8.0,
      enforceMaxDeliveryRadius:
          json['enforceMaxDeliveryRadius'] as bool? ?? true,
      longDistanceFeePerKm:
          (json['longDistanceFeePerKm'] as num?)?.toDouble() ?? 10.0,
      riderBasePayout: (json['riderBasePayout'] as num?)?.toDouble() ?? 23.0,
      riderBaseIncentive:
          (json['riderBaseIncentive'] as num?)?.toDouble() ?? 7.0,
      riderExtraPayoutPerKm:
          (json['riderExtraPayoutPerKm'] as num?)?.toDouble() ?? 7.0,
      riderExtraIncentivePerKm:
          (json['riderExtraIncentivePerKm'] as num?)?.toDouble() ?? 3.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'hotelCommissionPercent': hotelCommissionPercent,
      'competitorCommissionPercent': competitorCommissionPercent,
      'baseCouponAmount': baseCouponAmount,
      'couponStepIncrement': couponStepIncrement,
      'customerPlatformFee': customerPlatformFee,
      'packagingChargePercent': packagingChargePercent,
      'packagingChargeCap': packagingChargeCap,
      'gstRatePercent': gstRatePercent,
      'freeDeliveryThreshold': freeDeliveryThreshold,
      'slab1MaxOrder': slab1MaxOrder,
      'slab1Fee': slab1Fee,
      'slab2MaxOrder': slab2MaxOrder,
      'slab2Fee': slab2Fee,
      'slab3MaxOrder': slab3MaxOrder,
      'slab3Fee': slab3Fee,
      'baseDeliveryDistanceKm': baseDeliveryDistanceKm,
      'maxDeliveryRadiusKm': maxDeliveryRadiusKm,
      'enforceMaxDeliveryRadius': enforceMaxDeliveryRadius,
      'longDistanceFeePerKm': longDistanceFeePerKm,
      'riderBasePayout': riderBasePayout,
      'riderBaseIncentive': riderBaseIncentive,
      'riderExtraPayoutPerKm': riderExtraPayoutPerKm,
      'riderExtraIncentivePerKm': riderExtraIncentivePerKm,
    };
  }
}
