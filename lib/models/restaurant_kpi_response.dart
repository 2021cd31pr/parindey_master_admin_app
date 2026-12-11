class RestaurantKpiResponse {
  final String restaurantId;
  final String restaurantName;
  final String cityName;
  final bool active;
  final String ratingTier;
  final double dailySales;
  final double weeklySales;
  final double monthlySales;
  final double totalRevenue;
  final double rating;
  final int ratingCount;
  final int openComplaintsCount;
  final int resolvedComplaintsCount;
  final List<RestaurantTopDish> topDishes;
  final List<RestaurantComplaint> recentComplaints;
  final List<RestaurantReview> recentReviews;

  RestaurantKpiResponse({
    required this.restaurantId,
    required this.restaurantName,
    required this.cityName,
    required this.active,
    required this.ratingTier,
    required this.dailySales,
    required this.weeklySales,
    required this.monthlySales,
    required this.totalRevenue,
    required this.rating,
    required this.ratingCount,
    required this.openComplaintsCount,
    required this.resolvedComplaintsCount,
    required this.topDishes,
    required this.recentComplaints,
    required this.recentReviews,
  });

  factory RestaurantKpiResponse.fromJson(Map<String, dynamic> json) {
    return RestaurantKpiResponse(
      restaurantId: json['restaurantId']?.toString() ?? '',
      restaurantName: json['restaurantName']?.toString() ?? '',
      cityName: json['cityName']?.toString() ?? '',
      active: json['active'] as bool? ?? true,
      ratingTier: json['ratingTier']?.toString() ?? 'NEW',
      dailySales: (json['dailySales'] as num?)?.toDouble() ?? 0.0,
      weeklySales: (json['weeklySales'] as num?)?.toDouble() ?? 0.0,
      monthlySales: (json['monthlySales'] as num?)?.toDouble() ?? 0.0,
      totalRevenue: (json['totalRevenue'] as num?)?.toDouble() ?? 0.0,
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 0,
      openComplaintsCount: (json['openComplaintsCount'] as num?)?.toInt() ?? 0,
      resolvedComplaintsCount: (json['resolvedComplaintsCount'] as num?)?.toInt() ?? 0,
      topDishes: (json['topDishes'] as List<dynamic>?)
              ?.map((e) => RestaurantTopDish.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      recentComplaints: (json['recentComplaints'] as List<dynamic>?)
              ?.map((e) => RestaurantComplaint.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      recentReviews: (json['recentReviews'] as List<dynamic>?)
              ?.map((e) => RestaurantReview.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

class RestaurantTopDish {
  final String dishName;
  final String restaurantName;
  final int ordersCount;
  final double price;

  RestaurantTopDish({
    required this.dishName,
    required this.restaurantName,
    required this.ordersCount,
    required this.price,
  });

  factory RestaurantTopDish.fromJson(Map<String, dynamic> json) {
    return RestaurantTopDish(
      dishName: json['dishName']?.toString() ?? json['name']?.toString() ?? 'Dish Item',
      restaurantName: json['restaurantName']?.toString() ?? '',
      ordersCount: (json['ordersCount'] as num?)?.toInt() ?? (json['orderCount'] as num?)?.toInt() ?? 0,
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class RestaurantComplaint {
  final String complaintId;
  final String customerName;
  final String restaurantName;
  final String issueType;
  final String description;
  final String status;
  final String createdAt;

  RestaurantComplaint({
    required this.complaintId,
    required this.customerName,
    required this.restaurantName,
    required this.issueType,
    required this.description,
    required this.status,
    required this.createdAt,
  });

  factory RestaurantComplaint.fromJson(Map<String, dynamic> json) {
    return RestaurantComplaint(
      complaintId: json['complaintId']?.toString() ?? json['id']?.toString() ?? '',
      customerName: json['customerName']?.toString() ?? 'Customer',
      restaurantName: json['restaurantName']?.toString() ?? '',
      issueType: json['issueType']?.toString() ?? 'Issue',
      description: json['description']?.toString() ?? '',
      status: json['status']?.toString().toUpperCase() ?? 'OPEN',
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }
}

class RestaurantReview {
  final String customerName;
  final String restaurantName;
  final double rating;
  final String comment;
  final String timestamp;

  RestaurantReview({
    required this.customerName,
    required this.restaurantName,
    required this.rating,
    required this.comment,
    required this.timestamp,
  });

  factory RestaurantReview.fromJson(Map<String, dynamic> json) {
    return RestaurantReview(
      customerName: json['customerName']?.toString() ?? json['reviewerName']?.toString() ?? 'Customer',
      restaurantName: json['restaurantName']?.toString() ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      comment: json['comment']?.toString() ?? json['feedback']?.toString() ?? '',
      timestamp: json['timestamp']?.toString() ?? json['createdAt']?.toString() ?? '',
    );
  }
}
