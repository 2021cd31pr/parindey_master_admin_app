class AdminOrder {
  final String id;
  final String orderNumber;
  final String restaurantName;
  final String restaurantAddress;
  final String customerName;
  final String customerPhone;
  final String deliveryAddress;
  final double totalAmount;
  final String paymentMethod;
  final String status;
  final String createdAt;
  final String? deliveryPartnerId;
  final String? deliveryPartnerName;
  final String? deliveryPartnerPhone;
  final int itemsCount;
  final String? prepEndsAt;
  final int prepExtendedCount;
  final String? pickedUpAt;

  bool get isPendingOffer => status == 'RIDER_ASSIGNED';
  bool get hasRider => !isPendingOffer &&
      ((deliveryPartnerId?.trim().isNotEmpty ?? false) ||
      (deliveryPartnerPhone?.trim().isNotEmpty ?? false));
  bool get isClosed => status == 'DELIVERED' || status == 'CANCELLED';
  bool get needsDispatchReview => !isClosed && !isPendingOffer && !hasRider &&
      ((pickedUpAt?.isNotEmpty ?? false) ||
          const {
            'OUT_FOR_PICKUP', 'REACHED_RESTAURANT',
            'OUT_FOR_DELIVERY', 'ARRIVED_AT_CUSTOMER',
          }.contains(status));
  bool get needsRider => !isClosed && !isPendingOffer && !hasRider && !needsDispatchReview;

  // Financial Settlement Breakdown Fields
  final double foodSubtotal;
  final double packagingCharge;
  final double deliveryFee;
  final double longDistanceFee;
  final double platformFee;
  final double gstAmount;
  final double couponDiscount;
  final String appliedCouponCode;
  final double distanceKm;
  final double hotelCommissionPercent;
  final double competitorCommissionPercent;

  AdminOrder({
    required this.id,
    required this.orderNumber,
    required this.restaurantName,
    required this.restaurantAddress,
    required this.customerName,
    required this.customerPhone,
    required this.deliveryAddress,
    required this.totalAmount,
    this.paymentMethod = '',
    required this.status,
    required this.createdAt,
    this.deliveryPartnerId,
    this.deliveryPartnerName,
    this.deliveryPartnerPhone,
    this.itemsCount = 1,
    this.prepEndsAt,
    this.prepExtendedCount = 0,
    this.pickedUpAt,
    this.foodSubtotal = 0.0,
    this.packagingCharge = 0.0,
    this.deliveryFee = 0.0,
    this.longDistanceFee = 0.0,
    this.platformFee = 8.0,
    this.gstAmount = 0.0,
    this.couponDiscount = 0.0,
    this.appliedCouponCode = '',
    this.distanceKm = 1.5,
    this.hotelCommissionPercent = 18.0,
    this.competitorCommissionPercent = 28.0,
  });

  bool get isCod =>
      paymentMethod.toUpperCase() == 'COD' ||
      paymentMethod.toUpperCase() == 'CASH';

  factory AdminOrder.fromJson(Map<String, dynamic> json) {
    return AdminOrder(
      id: json['id']?.toString() ?? json['orderId']?.toString() ?? '',
      orderNumber: json['orderNumber']?.toString() ?? json['orderId']?.toString() ?? '#ORD',
      restaurantName: json['restaurantName']?.toString() ?? json['restaurant']?['name']?.toString() ?? 'Restaurant',
      restaurantAddress: json['restaurantAddress']?.toString() ?? json['restaurant']?['address']?.toString() ?? '',
      customerName: json['customerName']?.toString() ?? json['user']?['fullName']?.toString() ?? json['customerName']?.toString() ?? 'Customer',
      customerPhone: json['customerPhone']?.toString() ?? json['user']?['phone']?.toString() ?? json['customerPhone']?.toString() ?? '',
      deliveryAddress: json['deliveryAddress']?.toString() ?? json['address']?.toString() ?? '',
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? (json['totalPrice'] as num?)?.toDouble() ?? 0.0,
      paymentMethod: json['paymentMethod']?.toString() ?? json['paymentMode']?.toString() ?? json['paymentType']?.toString() ?? '',
      status: json['status']?.toString().trim().toUpperCase() ?? 'PLACED',
      createdAt: json['createdAt']?.toString() ?? json['orderTime']?.toString() ?? '',
      deliveryPartnerId: json['deliveryPartnerId']?.toString() ?? json['deliveryPartner']?['id']?.toString(),
      deliveryPartnerName: json['deliveryPartnerName']?.toString() ?? json['deliveryPartner']?['name']?.toString(),
      deliveryPartnerPhone: json['deliveryPartnerPhone']?.toString() ?? json['deliveryPartner']?['phone']?.toString(),
      itemsCount: (json['itemsCount'] as num?)?.toInt() ?? (json['items'] as List?)?.length ?? 1,
      prepEndsAt: json['prepEndsAt']?.toString() ?? json['estimatedPrepTime']?.toString(),
      prepExtendedCount: (json['prepExtendedCount'] as num?)?.toInt() ?? 0,
      pickedUpAt: json['pickedUpAt']?.toString(),
      foodSubtotal: (json['foodSubtotal'] as num?)?.toDouble() ?? (json['itemTotal'] as num?)?.toDouble() ?? 0.0,
      packagingCharge: (json['packagingCharge'] as num?)?.toDouble() ?? (json['packingCharge'] as num?)?.toDouble() ?? 0.0,
      deliveryFee: (json['deliveryFee'] as num?)?.toDouble() ?? (json['deliveryCharge'] as num?)?.toDouble() ?? 0.0,
      longDistanceFee: (json['longDistanceFee'] as num?)?.toDouble() ?? 0.0,
      platformFee: (json['platformFee'] as num?)?.toDouble() ?? 8.0,
      gstAmount: (json['gstAmount'] as num?)?.toDouble() ?? (json['taxAmount'] as num?)?.toDouble() ?? 0.0,
      couponDiscount: (json['couponDiscount'] as num?)?.toDouble() ?? (json['discount'] as num?)?.toDouble() ?? 0.0,
      appliedCouponCode: json['appliedCouponCode']?.toString() ?? json['couponCode']?.toString() ?? '',
      distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? (json['distance'] as num?)?.toDouble() ?? 1.5,
      hotelCommissionPercent: (json['hotelCommissionPercent'] as num?)?.toDouble() ?? 18.0,
      competitorCommissionPercent: (json['competitorCommissionPercent'] as num?)?.toDouble() ?? 28.0,
    );
  }
}
