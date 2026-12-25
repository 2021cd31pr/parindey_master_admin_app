class DeliveryPartner {
  final String id;
  final String name;
  final String phone;
  final String cityId;
  final String cityName;
  final String vehicleNumber;
  final String drivingLicenseNumber;
  final int age;
  final String upiId;
  final int unsettledCollectionPaise;
  final bool settlementRequired;
  final String? userId;
  final bool active;
  final String verificationStatus;
  final bool available;
  final double rating;
  final int ratingCount;
  final int totalDeliveries;
  final int activeOrderCount;
  final double floatingWalletBalance;
  final String createdAt;

  DeliveryPartner({
    required this.id,
    required this.name,
    required this.phone,
    required this.cityId,
    required this.cityName,
    required this.vehicleNumber,
    required this.drivingLicenseNumber,
    required this.age,
    this.upiId = '',
    this.unsettledCollectionPaise = 0,
    this.settlementRequired = false,
    this.userId,
    required this.active,
    this.verificationStatus = 'VERIFIED',
    required this.available,
    required this.rating,
    this.ratingCount = 0,
    required this.totalDeliveries,
    this.activeOrderCount = 0,
    this.floatingWalletBalance = 0.0,
    required this.createdAt,
  });

  bool get isFree => activeOrderCount == 0;
  bool get isWalletBlocked => settlementRequired || !active;
  double get floatingWalletInr => unsettledCollectionPaise > 0
      ? unsettledCollectionPaise / 100.0
      : floatingWalletBalance;
  double get remainingCodLimitInr =>
      (1000.0 - floatingWalletInr).clamp(0.0, 1000.0);
  bool get hasFloatingWalletData =>
      unsettledCollectionPaise > 0 || floatingWalletBalance > 0;

  static int compareFreeFirst(DeliveryPartner a, DeliveryPartner b) {
    final aFree = a.activeOrderCount == 0 ? 0 : 1;
    final bFree = b.activeOrderCount == 0 ? 0 : 1;
    if (aFree != bFree) return aFree.compareTo(bFree);
    final countCmp = a.activeOrderCount.compareTo(b.activeOrderCount);
    if (countCmp != 0) return countCmp;
    return b.rating.compareTo(a.rating);
  }

  factory DeliveryPartner.fromJson(Map<String, dynamic> json) {
    final phoneStr = json['phone']?.toString() ?? '';

    return DeliveryPartner(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Delivery Partner',
      phone: phoneStr,
      cityId: json['cityId']?.toString() ?? '',
      cityName: json['cityName']?.toString() ?? json['city']?.toString() ?? '',
      vehicleNumber: json['vehicleNumber']?.toString() ?? '',
      drivingLicenseNumber:
          json['drivingLicenseNumber']?.toString() ??
          json['dlNumber']?.toString() ??
          '',
      age: (json['age'] as num?)?.toInt() ?? 21,
      upiId: json['upiId']?.toString() ?? '',
      unsettledCollectionPaise:
          (json['unsettledCollectionPaise'] as num?)?.toInt() ?? 0,
      settlementRequired: json['settlementRequired'] == true,
      userId: json['userId']?.toString(),
      active: json['active'] as bool? ?? true,
      verificationStatus: json['verificationStatus']?.toString() ?? 'VERIFIED',
      available: json['available'] as bool? ?? true,
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 0,
      totalDeliveries: (json['totalDeliveries'] as num?)?.toInt() ?? 0,
      activeOrderCount: (json['activeOrderCount'] as num?)?.toInt() ?? 0,
      floatingWalletBalance:
          (json['floatingWalletBalance'] as num?)?.toDouble() ??
          (json['codCashCollectedByRider'] as num?)?.toDouble() ??
          0.0,
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }
}
