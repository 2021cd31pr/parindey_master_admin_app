import 'accounting_summary.dart';
import 'hotel_payout.dart';

class OrderItemDetail {
  final String id;
  final String dishName;
  final int quantity;
  final double unitPrice;
  final double subtotal;

  OrderItemDetail({
    required this.id,
    required this.dishName,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
  });

  factory OrderItemDetail.fromJson(Map<String, dynamic> json) {
    return OrderItemDetail(
      id: json['id']?.toString() ?? '',
      dishName: json['dishName']?.toString() ?? json['name']?.toString() ?? 'Item',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? (json['price'] as num?)?.toDouble() ?? 0.0,
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class HotelOrderItem {
  final String orderId;
  final String restaurantId;
  final String restaurantName;
  final String createdAt;
  final String status;
  final String paymentMethod;
  final String paymentStatus;
  final String customerName;
  final String customerPhone;
  final String deliveryAddress;
  final String? deliveryPartnerName;
  final String? deliveryPartnerPhone;
  final double distanceKm;
  final String itemsSummary;
  final List<OrderItemDetail> items;

  final double customerPaid;
  final double foodSubtotal;
  final double packagingCharge;
  final double deliveryFee;
  final double longDistanceFee;
  final double platformFee;
  final double gstForGovt;
  final double couponDiscount;
  final String appliedCouponCode;

  final double hotelCommissionPercent;
  final double competitorCommissionPercent;
  final double hotelCommissionEarned;
  final double payableToHotel;
  final double payableToDeliveryBoy;
  final double platformProfit;
  final bool estimatedLegacy;

  HotelOrderItem({
    required this.orderId,
    required this.restaurantId,
    required this.restaurantName,
    required this.createdAt,
    required this.status,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.customerName,
    required this.customerPhone,
    required this.deliveryAddress,
    this.deliveryPartnerName,
    this.deliveryPartnerPhone,
    this.distanceKm = 1.5,
    required this.itemsSummary,
    required this.items,
    this.customerPaid = 0.0,
    this.foodSubtotal = 0.0,
    this.packagingCharge = 0.0,
    this.deliveryFee = 0.0,
    this.longDistanceFee = 0.0,
    this.platformFee = 8.0,
    this.gstForGovt = 0.0,
    this.couponDiscount = 0.0,
    this.appliedCouponCode = '',
    this.hotelCommissionPercent = 18.0,
    this.competitorCommissionPercent = 30.0,
    this.hotelCommissionEarned = 0.0,
    this.payableToHotel = 0.0,
    this.payableToDeliveryBoy = 0.0,
    this.platformProfit = 0.0,
    this.estimatedLegacy = false,
  });

  factory HotelOrderItem.fromJson(Map<String, dynamic> json) {
    List<OrderItemDetail> itemList = [];
    if (json['items'] != null && json['items'] is List) {
      itemList = (json['items'] as List).map((i) => OrderItemDetail.fromJson(i)).toList();
    }

    return HotelOrderItem(
      orderId: json['orderId']?.toString() ?? json['id']?.toString() ?? '',
      restaurantId: json['restaurantId']?.toString() ?? '',
      restaurantName: json['restaurantName']?.toString() ?? 'Restaurant',
      createdAt: json['createdAt']?.toString() ?? '',
      status: json['status']?.toString().toUpperCase() ?? 'DELIVERED',
      paymentMethod: json['paymentMethod']?.toString() ?? 'ONLINE',
      paymentStatus: json['paymentStatus']?.toString() ?? 'PAID',
      customerName: json['customerName']?.toString() ?? 'Customer',
      customerPhone: json['customerPhone']?.toString() ?? '',
      deliveryAddress: json['deliveryAddress']?.toString() ?? '',
      deliveryPartnerName: json['deliveryPartnerName']?.toString(),
      deliveryPartnerPhone: json['deliveryPartnerPhone']?.toString(),
      distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 1.5,
      itemsSummary: json['itemsSummary']?.toString() ?? (itemList.isNotEmpty ? '${itemList.first.quantity}x ${itemList.first.dishName}' : 'Order Items'),
      items: itemList,
      customerPaid: (json['customerPaid'] as num?)?.toDouble() ?? (json['totalAmount'] as num?)?.toDouble() ?? 0.0,
      foodSubtotal: (json['foodSubtotal'] as num?)?.toDouble() ?? 0.0,
      packagingCharge: (json['packagingCharge'] as num?)?.toDouble() ?? 0.0,
      deliveryFee: (json['deliveryFee'] as num?)?.toDouble() ?? 0.0,
      longDistanceFee: (json['longDistanceFee'] as num?)?.toDouble() ?? 0.0,
      platformFee: (json['platformFee'] as num?)?.toDouble() ?? 8.0,
      gstForGovt: (json['gstForGovt'] as num?)?.toDouble() ?? (json['gstAmount'] as num?)?.toDouble() ?? 0.0,
      couponDiscount: (json['couponDiscount'] as num?)?.toDouble() ?? 0.0,
      appliedCouponCode: json['appliedCouponCode']?.toString() ?? '',
      hotelCommissionPercent: (json['hotelCommissionPercent'] as num?)?.toDouble() ?? 18.0,
      competitorCommissionPercent: (json['competitorCommissionPercent'] as num?)?.toDouble() ?? 30.0,
      hotelCommissionEarned: (json['hotelCommissionEarned'] as num?)?.toDouble() ?? 0.0,
      payableToHotel: (json['payableToHotel'] as num?)?.toDouble() ?? 0.0,
      payableToDeliveryBoy: (json['payableToDeliveryBoy'] as num?)?.toDouble() ?? 0.0,
      platformProfit: (json['platformProfit'] as num?)?.toDouble() ?? 0.0,
      estimatedLegacy: json['estimatedLegacy'] as bool? ?? false,
    );
  }
}

class AdminHotelAccountingResponse {
  final String restaurantId;
  final String restaurantName;
  final String cityName;
  final String address;
  final double currentHotelCommissionPercent;
  final double effectiveCompetitorCommissionPercent;
  final AccountingSummary summary;
  final List<HotelOrderItem> orders;
  final int totalElements;
  final int totalPages;
  final int currentPage;
  final int pageSize;
  final double lifetimeEarnedPayable;
  final double lifetimePaidToHotel;
  final double lifetimePendingAmountToGive;
  final List<HotelPayoutDto> payouts;

  AdminHotelAccountingResponse({
    required this.restaurantId,
    required this.restaurantName,
    required this.cityName,
    required this.address,
    this.currentHotelCommissionPercent = 18.0,
    this.effectiveCompetitorCommissionPercent = 30.0,
    required this.summary,
    required this.orders,
    this.totalElements = 0,
    this.totalPages = 1,
    this.currentPage = 0,
    this.pageSize = 20,
    this.lifetimeEarnedPayable = 0.0,
    this.lifetimePaidToHotel = 0.0,
    this.lifetimePendingAmountToGive = 0.0,
    this.payouts = const [],
  });

  factory AdminHotelAccountingResponse.fromJson(Map<String, dynamic> json) {
    AccountingSummary summaryObj;
    if (json['summary'] != null && json['summary'] is Map<String, dynamic>) {
      summaryObj = AccountingSummary.fromJson(json['summary']);
    } else {
      summaryObj = AccountingSummary.fromJson(json);
    }

    List<HotelOrderItem> orderList = [];
    if (json['orders'] != null && json['orders'] is List) {
      orderList = (json['orders'] as List).map((i) => HotelOrderItem.fromJson(i)).toList();
    } else if (json['content'] != null && json['content'] is List) {
      orderList = (json['content'] as List).map((i) => HotelOrderItem.fromJson(i)).toList();
    }

    List<HotelPayoutDto> payoutList = [];
    if (json['payouts'] != null && json['payouts'] is List) {
      payoutList = (json['payouts'] as List).map((i) => HotelPayoutDto.fromJson(i)).toList();
    }

    final earned = (json['lifetimeEarnedPayable'] as num?)?.toDouble() ?? summaryObj.totalPayableToHotel;
    final paid = (json['lifetimePaidToHotel'] as num?)?.toDouble() ?? 0.0;
    final pending = (json['lifetimePendingAmountToGive'] as num?)?.toDouble() ??
        (earned - paid < 0 ? 0.0 : earned - paid);

    return AdminHotelAccountingResponse(
      restaurantId: json['restaurantId']?.toString() ?? json['id']?.toString() ?? '',
      restaurantName: json['restaurantName']?.toString() ?? 'Hotel',
      cityName: json['cityName']?.toString() ?? 'City',
      address: json['address']?.toString() ?? '',
      currentHotelCommissionPercent: (json['currentHotelCommissionPercent'] as num?)?.toDouble() ?? 18.0,
      effectiveCompetitorCommissionPercent: (json['effectiveCompetitorCommissionPercent'] as num?)?.toDouble() ?? 30.0,
      summary: summaryObj,
      orders: orderList,
      totalElements: (json['totalElements'] as num?)?.toInt() ?? orderList.length,
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 1,
      currentPage: (json['currentPage'] as num?)?.toInt() ?? (json['number'] as num?)?.toInt() ?? 0,
      pageSize: (json['pageSize'] as num?)?.toInt() ?? (json['size'] as num?)?.toInt() ?? 20,
      lifetimeEarnedPayable: earned,
      lifetimePaidToHotel: paid,
      lifetimePendingAmountToGive: pending,
      payouts: payoutList,
    );
  }
}