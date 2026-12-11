class HotelPayoutDto {
  final String id;
  final String billNumber;
  final String restaurantId;
  final String restaurantName;
  final String? periodFrom;
  final String? periodTo;
  final int ordersCount;
  final double grossFoodSales;
  final double commissionDeducted;
  final double netPayableAtBilling;
  final double amount;
  final String paymentMode;
  final String referenceNumber;
  final String notes;
  final String paidAt;
  final String createdAt;

  HotelPayoutDto({
    required this.id,
    required this.billNumber,
    required this.restaurantId,
    required this.restaurantName,
    this.periodFrom,
    this.periodTo,
    this.ordersCount = 0,
    this.grossFoodSales = 0.0,
    this.commissionDeducted = 0.0,
    this.netPayableAtBilling = 0.0,
    required this.amount,
    this.paymentMode = 'BANK_TRANSFER',
    this.referenceNumber = '',
    this.notes = '',
    this.paidAt = '',
    this.createdAt = '',
  });

  factory HotelPayoutDto.fromJson(Map<String, dynamic> json) {
    return HotelPayoutDto(
      id: json['id']?.toString() ?? '',
      billNumber: json['billNumber']?.toString() ?? 'INV-HTL',
      restaurantId: json['restaurantId']?.toString() ?? '',
      restaurantName: json['restaurantName']?.toString() ?? 'Restaurant',
      periodFrom: json['periodFrom']?.toString(),
      periodTo: json['periodTo']?.toString(),
      ordersCount: (json['ordersCount'] as num?)?.toInt() ?? 0,
      grossFoodSales: (json['grossFoodSales'] as num?)?.toDouble() ?? 0.0,
      commissionDeducted: (json['commissionDeducted'] as num?)?.toDouble() ?? 0.0,
      netPayableAtBilling: (json['netPayableAtBilling'] as num?)?.toDouble() ?? 0.0,
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      paymentMode: json['paymentMode']?.toString() ?? 'BANK_TRANSFER',
      referenceNumber: json['referenceNumber']?.toString() ?? '',
      notes: json['notes']?.toString() ?? '',
      paidAt: json['paidAt']?.toString() ?? '',
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }
}

class HotelPayoutActionResponse {
  final HotelPayoutDto payout;
  final double lifetimeEarnedPayable;
  final double lifetimePaidToHotel;
  final double pendingAmountToGive;

  HotelPayoutActionResponse({
    required this.payout,
    this.lifetimeEarnedPayable = 0.0,
    this.lifetimePaidToHotel = 0.0,
    this.pendingAmountToGive = 0.0,
  });

  factory HotelPayoutActionResponse.fromJson(Map<String, dynamic> json) {
    return HotelPayoutActionResponse(
      payout: HotelPayoutDto.fromJson((json['payout'] as Map<String, dynamic>?) ?? json),
      lifetimeEarnedPayable: (json['lifetimeEarnedPayable'] as num?)?.toDouble() ?? 0.0,
      lifetimePaidToHotel: (json['lifetimePaidToHotel'] as num?)?.toDouble() ?? 0.0,
      pendingAmountToGive: (json['pendingAmountToGive'] as num?)?.toDouble() ?? 0.0,
    );
  }
}