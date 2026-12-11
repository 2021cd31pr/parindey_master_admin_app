class RestaurantApplication {
  final String id;
  final String restaurantName;
  final String description;
  final String address;
  final String cityName;
  final double latitude;
  final double longitude;
  final String foodLicenseNumber;
  final String imageUrl;
  final String ownerFullName;
  final String ownerPhone;
  final String ownerEmail;
  final String status;
  final String? assignedUsername;
  final String? rejectionReason;
  final String? adminNotes;
  final String createdAt;

  RestaurantApplication({
    required this.id,
    required this.restaurantName,
    required this.description,
    required this.address,
    required this.cityName,
    required this.latitude,
    required this.longitude,
    required this.foodLicenseNumber,
    required this.imageUrl,
    required this.ownerFullName,
    required this.ownerPhone,
    required this.ownerEmail,
    required this.status,
    this.assignedUsername,
    this.rejectionReason,
    this.adminNotes,
    required this.createdAt,
  });

  factory RestaurantApplication.fromJson(Map<String, dynamic> json) {
    final rawId = json['id']?.toString() ??
        json['applicationId']?.toString() ??
        json['restaurantId']?.toString() ??
        json['_id']?.toString() ??
        '';

    final name = json['restaurantName']?.toString() ?? json['name']?.toString() ?? json['title']?.toString() ?? 'Restaurant Shop';

    return RestaurantApplication(
      id: rawId.isNotEmpty ? rawId : 'app_${name.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toLowerCase()}',
      restaurantName: name,
      description: json['description']?.toString() ?? '',
      address: json['address']?.toString() ?? json['streetAddress']?.toString() ?? '',
      cityName: json['cityName']?.toString() ?? json['city']?.toString() ?? json['cityId']?.toString() ?? '',
      latitude: (json['latitude'] as num?)?.toDouble() ?? (json['lat'] as num?)?.toDouble() ?? 18.9220,
      longitude: (json['longitude'] as num?)?.toDouble() ?? (json['lng'] as num?)?.toDouble() ?? 72.8347,
      foodLicenseNumber: json['foodLicenseNumber']?.toString() ?? json['fssaiLicenseNumber']?.toString() ?? json['fssai']?.toString() ?? '',
      imageUrl: json['imageUrl']?.toString() ?? json['image']?.toString() ?? json['photo']?.toString() ?? '',
      ownerFullName: json['ownerFullName']?.toString() ?? json['ownerName']?.toString() ?? json['applicantName']?.toString() ?? 'Owner',
      ownerPhone: json['ownerPhone']?.toString() ?? json['phone']?.toString() ?? json['mobile']?.toString() ?? '',
      ownerEmail: json['ownerEmail']?.toString() ?? json['email']?.toString() ?? '',
      status: json['status']?.toString().toUpperCase() ?? 'PENDING',
      assignedUsername: json['assignedUsername']?.toString() ?? json['username']?.toString(),
      rejectionReason: json['rejectionReason']?.toString() ?? json['reason']?.toString(),
      adminNotes: json['adminNotes']?.toString() ?? json['notes']?.toString(),
      createdAt: json['createdAt']?.toString() ?? json['createdDate']?.toString() ?? '',
    );
  }
}
