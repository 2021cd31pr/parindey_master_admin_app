class Restaurant {
  final String id;
  final String name;
  final String description;
  final String cityId;
  final String cityName;
  final String address;
  final double latitude;
  final double longitude;
  final String foodLicenseNumber;
  final String imageUrl;
  final String ownerUserId;
  final double rating;
  final int ratingCount;
  final bool active;
  final double? competitorCommissionPercent;

  Restaurant({
    required this.id,
    required this.name,
    required this.description,
    required this.cityId,
    required this.cityName,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.foodLicenseNumber,
    required this.imageUrl,
    required this.ownerUserId,
    required this.rating,
    required this.ratingCount,
    required this.active,
    this.competitorCommissionPercent,
  });

  factory Restaurant.fromJson(Map<String, dynamic> json) {
    String extractedCityId = json['cityId']?.toString() ?? '';
    if (extractedCityId.isEmpty && json['city'] != null && json['city'] is Map) {
      extractedCityId = json['city']['id']?.toString() ?? '';
    }

    String extractedCityName = json['cityName']?.toString() ?? '';
    if (extractedCityName.isEmpty && json['city'] != null && json['city'] is Map) {
      extractedCityName = json['city']['name']?.toString() ?? '';
    }

    return Restaurant(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      cityId: extractedCityId,
      cityName: extractedCityName,
      address: json['address']?.toString() ?? '',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      foodLicenseNumber: json['foodLicenseNumber']?.toString() ?? '',
      imageUrl: json['imageUrl']?.toString() ?? '',
      ownerUserId: json['ownerUserId']?.toString() ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 0,
      active: json['active'] as bool? ?? true,
      competitorCommissionPercent: (json['competitorCommissionPercent'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id.isNotEmpty) 'id': id,
      'name': name,
      'description': description,
      'cityId': cityId,
      'cityName': cityName,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'foodLicenseNumber': foodLicenseNumber,
      'imageUrl': imageUrl,
      'ownerUserId': ownerUserId,
      'rating': rating,
      'ratingCount': ratingCount,
      'active': active,
      if (competitorCommissionPercent != null) 'competitorCommissionPercent': competitorCommissionPercent,
    };
  }
}
