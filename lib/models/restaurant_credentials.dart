class RestaurantCredentials {
  final String restaurantId;
  final String restaurantName;
  final String? ownerUserId;
  final String ownerUsername;
  final String assignedPassword;
  final String ownerPhone;
  final String ownerFullName;
  final bool accountActive;
  final bool hasAccount;

  RestaurantCredentials({
    required this.restaurantId,
    required this.restaurantName,
    this.ownerUserId,
    required this.ownerUsername,
    required this.assignedPassword,
    required this.ownerPhone,
    required this.ownerFullName,
    required this.accountActive,
    required this.hasAccount,
  });

  factory RestaurantCredentials.fromJson(Map<String, dynamic> json) {
    return RestaurantCredentials(
      restaurantId: json['restaurantId']?.toString() ?? '',
      restaurantName: json['restaurantName']?.toString() ?? '',
      ownerUserId: json['ownerUserId']?.toString(),
      ownerUsername: json['ownerUsername']?.toString() ?? '',
      assignedPassword: json['assignedPassword']?.toString() ?? '',
      ownerPhone: json['ownerPhone']?.toString() ?? '',
      ownerFullName: json['ownerFullName']?.toString() ?? '',
      accountActive: json['accountActive'] as bool? ?? false,
      hasAccount: json['hasAccount'] as bool? ?? false,
    );
  }
}
