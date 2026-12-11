class AccountingSummary {
  final int totalOrders;
  final int deliveredOrders;
  final int activeOrders;
  final int cancelledOrders;
  final double totalCustomerPaid;
  final double totalFoodSubtotal;
  final double totalPackagingCharge;
  final double totalDeliveryFeeCollected;
  final double totalPlatformFeeCollected;
  final double totalGstForGovt;
  final double totalCouponDiscount;
  final double totalHotelCommissionEarned;
  final double totalPayableToHotel;
  final double totalPayableToDeliveryBoy;
  final double totalPlatformProfit;

  AccountingSummary({
    this.totalOrders = 0,
    this.deliveredOrders = 0,
    this.activeOrders = 0,
    this.cancelledOrders = 0,
    this.totalCustomerPaid = 0.0,
    this.totalFoodSubtotal = 0.0,
    this.totalPackagingCharge = 0.0,
    this.totalDeliveryFeeCollected = 0.0,
    this.totalPlatformFeeCollected = 0.0,
    this.totalGstForGovt = 0.0,
    this.totalCouponDiscount = 0.0,
    this.totalHotelCommissionEarned = 0.0,
    this.totalPayableToHotel = 0.0,
    this.totalPayableToDeliveryBoy = 0.0,
    this.totalPlatformProfit = 0.0,
  });

  factory AccountingSummary.fromJson(Map<String, dynamic> json) {
    return AccountingSummary(
      totalOrders: (json['totalOrders'] as num?)?.toInt() ?? 0,
      deliveredOrders: (json['deliveredOrders'] as num?)?.toInt() ?? 0,
      activeOrders: (json['activeOrders'] as num?)?.toInt() ?? 0,
      cancelledOrders: (json['cancelledOrders'] as num?)?.toInt() ?? 0,
      totalCustomerPaid: (json['totalCustomerPaid'] as num?)?.toDouble() ?? 0.0,
      totalFoodSubtotal: (json['totalFoodSubtotal'] as num?)?.toDouble() ?? 0.0,
      totalPackagingCharge: (json['totalPackagingCharge'] as num?)?.toDouble() ?? 0.0,
      totalDeliveryFeeCollected: (json['totalDeliveryFeeCollected'] as num?)?.toDouble() ?? 0.0,
      totalPlatformFeeCollected: (json['totalPlatformFeeCollected'] as num?)?.toDouble() ?? 0.0,
      totalGstForGovt: (json['totalGstForGovt'] as num?)?.toDouble() ?? 0.0,
      totalCouponDiscount: (json['totalCouponDiscount'] as num?)?.toDouble() ?? 0.0,
      totalHotelCommissionEarned: (json['totalHotelCommissionEarned'] as num?)?.toDouble() ?? 0.0,
      totalPayableToHotel: (json['totalPayableToHotel'] as num?)?.toDouble() ?? 0.0,
      totalPayableToDeliveryBoy: (json['totalPayableToDeliveryBoy'] as num?)?.toDouble() ?? 0.0,
      totalPlatformProfit: (json['totalPlatformProfit'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class HotelAccountingItem {
  final String restaurantId;
  final String restaurantName;
  final String cityName;
  final int totalOrders;
  final int deliveredOrders;
  final int cancelledOrders;
  final double totalCustomerPaid;
  final double totalPackagingCharge;
  final double totalPlatformFeeCollected;
  final double totalGstForGovt;
  final double totalHotelCommissionEarned;
  final double totalPayableToHotel;
  final double totalPayableToDeliveryBoy;
  final double totalPlatformProfit;
  final double lifetimePaidToHotel;
  final double lifetimePendingAmountToGive;

  HotelAccountingItem({
    required this.restaurantId,
    required this.restaurantName,
    required this.cityName,
    this.totalOrders = 0,
    this.deliveredOrders = 0,
    this.cancelledOrders = 0,
    this.totalCustomerPaid = 0.0,
    this.totalPackagingCharge = 0.0,
    this.totalPlatformFeeCollected = 0.0,
    this.totalGstForGovt = 0.0,
    this.totalHotelCommissionEarned = 0.0,
    this.totalPayableToHotel = 0.0,
    this.totalPayableToDeliveryBoy = 0.0,
    this.totalPlatformProfit = 0.0,
    this.lifetimePaidToHotel = 0.0,
    this.lifetimePendingAmountToGive = 0.0,
  });

  factory HotelAccountingItem.fromJson(Map<String, dynamic> json) {
    final payable = (json['totalPayableToHotel'] as num?)?.toDouble() ?? 0.0;
    final paid = (json['lifetimePaidToHotel'] as num?)?.toDouble() ?? 0.0;
    final pending = (json['lifetimePendingAmountToGive'] as num?)?.toDouble() ??
        (payable - paid < 0 ? 0.0 : payable - paid);
    return HotelAccountingItem(
      restaurantId: json['restaurantId']?.toString() ?? json['id']?.toString() ?? '',
      restaurantName: json['restaurantName']?.toString() ?? json['name']?.toString() ?? 'Hotel',
      cityName: json['cityName']?.toString() ?? json['city']?.toString() ?? 'City',
      totalOrders: (json['totalOrders'] as num?)?.toInt() ?? 0,
      deliveredOrders: (json['deliveredOrders'] as num?)?.toInt() ?? 0,
      cancelledOrders: (json['cancelledOrders'] as num?)?.toInt() ?? 0,
      totalCustomerPaid: (json['totalCustomerPaid'] as num?)?.toDouble() ?? 0.0,
      totalPackagingCharge: (json['totalPackagingCharge'] as num?)?.toDouble() ?? 0.0,
      totalPlatformFeeCollected: (json['totalPlatformFeeCollected'] as num?)?.toDouble() ?? 0.0,
      totalGstForGovt: (json['totalGstForGovt'] as num?)?.toDouble() ?? 0.0,
      totalHotelCommissionEarned: (json['totalHotelCommissionEarned'] as num?)?.toDouble() ?? 0.0,
      totalPayableToHotel: payable,
      totalPayableToDeliveryBoy: (json['totalPayableToDeliveryBoy'] as num?)?.toDouble() ?? 0.0,
      totalPlatformProfit: (json['totalPlatformProfit'] as num?)?.toDouble() ?? 0.0,
      lifetimePaidToHotel: paid,
      lifetimePendingAmountToGive: pending,
    );
  }
}

class AdminAllHotelsAccountingResponse {
  final AccountingSummary overallSummary;
  final List<HotelAccountingItem> hotels;

  AdminAllHotelsAccountingResponse({
    required this.overallSummary,
    required this.hotels,
  });

  factory AdminAllHotelsAccountingResponse.fromJson(Map<String, dynamic> json) {
    AccountingSummary summaryObj;
    if (json['overallSummary'] != null && json['overallSummary'] is Map<String, dynamic>) {
      summaryObj = AccountingSummary.fromJson(json['overallSummary']);
    } else {
      summaryObj = AccountingSummary.fromJson(json);
    }

    List<HotelAccountingItem> hotelList = [];
    if (json['hotels'] != null && json['hotels'] is List) {
      hotelList = (json['hotels'] as List).map((i) => HotelAccountingItem.fromJson(i)).toList();
    }

    return AdminAllHotelsAccountingResponse(
      overallSummary: summaryObj,
      hotels: hotelList,
    );
  }
}