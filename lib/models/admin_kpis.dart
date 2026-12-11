class AdminKpis {
  final int totalCities;
  final int totalRestaurants;
  final int activeRestaurants;
  final double averagePlatformRating;
  final int totalRatingsCount;
  final int topRatedRestaurantsCount;

  AdminKpis({
    required this.totalCities,
    required this.totalRestaurants,
    required this.activeRestaurants,
    required this.averagePlatformRating,
    required this.totalRatingsCount,
    required this.topRatedRestaurantsCount,
  });

  factory AdminKpis.fromJson(Map<String, dynamic> json) {
    return AdminKpis(
      totalCities: (json['totalCities'] as num?)?.toInt() ?? 0,
      totalRestaurants: (json['totalRestaurants'] as num?)?.toInt() ?? 0,
      activeRestaurants: (json['activeRestaurants'] as num?)?.toInt() ?? 0,
      averagePlatformRating: (json['averagePlatformRating'] as num?)?.toDouble() ?? 0.0,
      totalRatingsCount: (json['totalRatingsCount'] as num?)?.toInt() ?? 0,
      topRatedRestaurantsCount: (json['topRatedRestaurantsCount'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalCities': totalCities,
      'totalRestaurants': totalRestaurants,
      'activeRestaurants': activeRestaurants,
      'averagePlatformRating': averagePlatformRating,
      'totalRatingsCount': totalRatingsCount,
      'topRatedRestaurantsCount': topRatedRestaurantsCount,
    };
  }
}
