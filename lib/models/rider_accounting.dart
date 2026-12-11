class RiderOverallSummary {
  final int totalRiders;
  final int activeRiders;
  final int totalOrders;
  final int deliveredOrders;
  final int activeOrders;
  final int cancelledOrders;
  final double totalDeliveredEarnedPayout;
  final double totalActiveInProgressPayout;
  final double totalOrderPayout;
  final double totalPaidToRiders;
  final double totalPendingAmountToGive;
  final double totalCodCashCollectedByRiders;
  final double totalNetPayableAfterCod;
  final int totalPayoutTransactions;
  final double lifetimeEarnedPayout;
  final double lifetimePaidToRiders;
  final double lifetimePendingAmountToGive;

  RiderOverallSummary({
    this.totalRiders = 0,
    this.activeRiders = 0,
    this.totalOrders = 0,
    this.deliveredOrders = 0,
    this.activeOrders = 0,
    this.cancelledOrders = 0,
    this.totalDeliveredEarnedPayout = 0.0,
    this.totalActiveInProgressPayout = 0.0,
    this.totalOrderPayout = 0.0,
    this.totalPaidToRiders = 0.0,
    this.totalPendingAmountToGive = 0.0,
    this.totalCodCashCollectedByRiders = 0.0,
    this.totalNetPayableAfterCod = 0.0,
    this.totalPayoutTransactions = 0,
    this.lifetimeEarnedPayout = 0.0,
    this.lifetimePaidToRiders = 0.0,
    this.lifetimePendingAmountToGive = 0.0,
  });

  factory RiderOverallSummary.fromJson(Map<String, dynamic> json) {
    return RiderOverallSummary(
      totalRiders: (json['totalRiders'] as num?)?.toInt() ?? 0,
      activeRiders: (json['activeRiders'] as num?)?.toInt() ?? 0,
      totalOrders: (json['totalOrders'] as num?)?.toInt() ?? 0,
      deliveredOrders: (json['deliveredOrders'] as num?)?.toInt() ?? 0,
      activeOrders: (json['activeOrders'] as num?)?.toInt() ?? 0,
      cancelledOrders: (json['cancelledOrders'] as num?)?.toInt() ?? 0,
      totalDeliveredEarnedPayout: (json['totalDeliveredEarnedPayout'] as num?)?.toDouble() ?? 0.0,
      totalActiveInProgressPayout: (json['totalActiveInProgressPayout'] as num?)?.toDouble() ?? 0.0,
      totalOrderPayout: (json['totalOrderPayout'] as num?)?.toDouble() ?? 0.0,
      totalPaidToRiders: (json['totalPaidToRiders'] as num?)?.toDouble() ?? (json['totalPaidToRider'] as num?)?.toDouble() ?? 0.0,
      totalPendingAmountToGive: (json['totalPendingAmountToGive'] as num?)?.toDouble() ?? (json['pendingAmountToGive'] as num?)?.toDouble() ?? 0.0,
      totalCodCashCollectedByRiders: (json['totalCodCashCollectedByRiders'] as num?)?.toDouble() ?? 0.0,
      totalNetPayableAfterCod: (json['totalNetPayableAfterCod'] as num?)?.toDouble() ?? 0.0,
      totalPayoutTransactions: (json['totalPayoutTransactions'] as num?)?.toInt() ?? 0,
      lifetimeEarnedPayout: (json['lifetimeEarnedPayout'] as num?)?.toDouble() ?? 0.0,
      lifetimePaidToRiders: (json['lifetimePaidToRiders'] as num?)?.toDouble() ?? 0.0,
      lifetimePendingAmountToGive: (json['lifetimePendingAmountToGive'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class RiderAccountingItem {
  final String deliveryPartnerId;
  final String name;
  final String phone;
  final String cityId;
  final String cityName;
  final String vehicleNumber;
  final bool active;
  final bool available;
  final double rating;
  final int totalOrders;
  final int deliveredOrders;
  final int activeOrders;
  final int cancelledOrders;
  final double totalDistanceKm;

  final double deliveredEarnedPayout;
  final double activeInProgressPayout;
  final double totalOrderPayout;
  final double totalPaidToRider;
  final double pendingAmountToGive;
  final double codCashCollectedByRider;
  final double netPayableAfterCod;
  final int payoutCount;

  final double lifetimeEarnedPayout;
  final double lifetimePaidToRider;
  final double lifetimePendingAmountToGive;
  final String? lastDeliveryAt;
  final String? lastPayoutAt;

  RiderAccountingItem({
    required this.deliveryPartnerId,
    required this.name,
    required this.phone,
    required this.cityId,
    required this.cityName,
    required this.vehicleNumber,
    required this.active,
    required this.available,
    required this.rating,
    this.totalOrders = 0,
    this.deliveredOrders = 0,
    this.activeOrders = 0,
    this.cancelledOrders = 0,
    this.totalDistanceKm = 0.0,
    this.deliveredEarnedPayout = 0.0,
    this.activeInProgressPayout = 0.0,
    this.totalOrderPayout = 0.0,
    this.totalPaidToRider = 0.0,
    this.pendingAmountToGive = 0.0,
    this.codCashCollectedByRider = 0.0,
    this.netPayableAfterCod = 0.0,
    this.payoutCount = 0,
    this.lifetimeEarnedPayout = 0.0,
    this.lifetimePaidToRider = 0.0,
    this.lifetimePendingAmountToGive = 0.0,
    this.lastDeliveryAt,
    this.lastPayoutAt,
  });

  factory RiderAccountingItem.fromJson(Map<String, dynamic> json) {
    final earned = (json['lifetimeEarnedPayout'] as num?)?.toDouble() ?? (json['deliveredEarnedPayout'] as num?)?.toDouble() ?? 0.0;
    final paid = (json['lifetimePaidToRider'] as num?)?.toDouble() ?? (json['totalPaidToRider'] as num?)?.toDouble() ?? 0.0;
    final pending = (json['lifetimePendingAmountToGive'] as num?)?.toDouble() ?? (json['pendingAmountToGive'] as num?)?.toDouble() ?? (earned - paid);

    return RiderAccountingItem(
      deliveryPartnerId: json['deliveryPartnerId']?.toString() ?? json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? json['riderName']?.toString() ?? 'Rider',
      phone: json['phone']?.toString() ?? json['riderPhone']?.toString() ?? '',
      cityId: json['cityId']?.toString() ?? '',
      cityName: json['cityName']?.toString() ?? json['city']?.toString() ?? 'City',
      vehicleNumber: json['vehicleNumber']?.toString() ?? '',
      active: json['active'] as bool? ?? true,
      available: json['available'] as bool? ?? true,
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      totalOrders: (json['totalOrders'] as num?)?.toInt() ?? 0,
      deliveredOrders: (json['deliveredOrders'] as num?)?.toInt() ?? 0,
      activeOrders: (json['activeOrders'] as num?)?.toInt() ?? 0,
      cancelledOrders: (json['cancelledOrders'] as num?)?.toInt() ?? 0,
      totalDistanceKm: (json['totalDistanceKm'] as num?)?.toDouble() ?? 0.0,
      deliveredEarnedPayout: (json['deliveredEarnedPayout'] as num?)?.toDouble() ?? 0.0,
      activeInProgressPayout: (json['activeInProgressPayout'] as num?)?.toDouble() ?? 0.0,
      totalOrderPayout: (json['totalOrderPayout'] as num?)?.toDouble() ?? 0.0,
      totalPaidToRider: paid,
      pendingAmountToGive: pending,
      codCashCollectedByRider: (json['codCashCollectedByRider'] as num?)?.toDouble() ?? 0.0,
      netPayableAfterCod: (json['netPayableAfterCod'] as num?)?.toDouble() ?? 0.0,
      payoutCount: (json['payoutCount'] as num?)?.toInt() ?? 0,
      lifetimeEarnedPayout: earned,
      lifetimePaidToRider: paid,
      lifetimePendingAmountToGive: pending,
      lastDeliveryAt: json['lastDeliveryAt']?.toString(),
      lastPayoutAt: json['lastPayoutAt']?.toString(),
    );
  }
}

class AdminAllRidersAccountingResponse {
  final RiderOverallSummary overallSummary;
  final List<RiderAccountingItem> riders;

  AdminAllRidersAccountingResponse({
    required this.overallSummary,
    required this.riders,
  });

  factory AdminAllRidersAccountingResponse.fromJson(Map<String, dynamic> json) {
    RiderOverallSummary summaryObj;
    if (json['overallSummary'] != null && json['overallSummary'] is Map<String, dynamic>) {
      summaryObj = RiderOverallSummary.fromJson(json['overallSummary']);
    } else {
      summaryObj = RiderOverallSummary.fromJson(json);
    }

    List<RiderAccountingItem> riderList = [];
    if (json['riders'] != null && json['riders'] is List) {
      riderList = (json['riders'] as List).map((i) => RiderAccountingItem.fromJson(i)).toList();
    }

    return AdminAllRidersAccountingResponse(
      overallSummary: summaryObj,
      riders: riderList,
    );
  }
}
