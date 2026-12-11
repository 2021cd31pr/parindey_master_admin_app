class AdminKpiResponse {
  final double dailySales;
  final double weeklySales;
  final double monthlySales;
  final double totalRevenue;
  final int totalCities;
  final int totalRestaurants;
  final int activeRestaurants;
  final double averagePlatformRating;
  final int totalRatingsCount;
  final int openComplaintsCount;
  final List<TopDishKpi> topDishes;
  final List<CustomerComplaintKpi> recentComplaints;
  final List<CustomerReviewKpi> recentReviews;

  AdminKpiResponse({
    required this.dailySales,
    required this.weeklySales,
    required this.monthlySales,
    required this.totalRevenue,
    required this.totalCities,
    required this.totalRestaurants,
    required this.activeRestaurants,
    required this.averagePlatformRating,
    required this.totalRatingsCount,
    required this.openComplaintsCount,
    required this.topDishes,
    required this.recentComplaints,
    required this.recentReviews,
  });

  factory AdminKpiResponse.fromJson(Map<String, dynamic> json) {
    return AdminKpiResponse(
      dailySales: (json['dailySales'] as num?)?.toDouble() ?? 0.0,
      weeklySales: (json['weeklySales'] as num?)?.toDouble() ?? 0.0,
      monthlySales: (json['monthlySales'] as num?)?.toDouble() ?? 0.0,
      totalRevenue: (json['totalRevenue'] as num?)?.toDouble() ?? 0.0,
      totalCities: (json['totalCities'] as num?)?.toInt() ?? 0,
      totalRestaurants: (json['totalRestaurants'] as num?)?.toInt() ?? 0,
      activeRestaurants: (json['activeRestaurants'] as num?)?.toInt() ?? 0,
      averagePlatformRating: (json['averagePlatformRating'] as num?)?.toDouble() ?? 0.0,
      totalRatingsCount: (json['totalRatingsCount'] as num?)?.toInt() ?? 0,
      openComplaintsCount: (json['openComplaintsCount'] as num?)?.toInt() ?? 0,
      topDishes: json['topDishes'] != null && json['topDishes'] is List
          ? (json['topDishes'] as List).map((i) => TopDishKpi.fromJson(i)).toList()
          : [],
      recentComplaints: json['recentComplaints'] != null && json['recentComplaints'] is List
          ? (json['recentComplaints'] as List).map((i) => CustomerComplaintKpi.fromJson(i)).toList()
          : [],
      recentReviews: json['recentReviews'] != null && json['recentReviews'] is List
          ? (json['recentReviews'] as List).map((i) => CustomerReviewKpi.fromJson(i)).toList()
          : [],
    );
  }
}

class TopDishKpi {
  final String id;
  final String dishName;
  final String restaurantName;
  final int orderCount;
  final double price;
  final String imageUrl;

  TopDishKpi({
    required this.id,
    required this.dishName,
    required this.restaurantName,
    required this.orderCount,
    required this.price,
    required this.imageUrl,
  });

  factory TopDishKpi.fromJson(Map<String, dynamic> json) {
    return TopDishKpi(
      id: json['id']?.toString() ?? '',
      dishName: json['dishName']?.toString() ?? json['name']?.toString() ?? 'Dish Item',
      restaurantName: json['restaurantName']?.toString() ?? '',
      orderCount: (json['orderCount'] as num?)?.toInt() ?? 0,
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      imageUrl: json['imageUrl']?.toString() ?? '',
    );
  }
}

class CustomerComplaintKpi {
  final String id;
  final String customerName;
  final String restaurantName;
  final String issueType;
  final String status;
  final String description;
  final String createdAt;

  CustomerComplaintKpi({
    required this.id,
    required this.customerName,
    required this.restaurantName,
    required this.issueType,
    required this.status,
    required this.description,
    required this.createdAt,
  });

  factory CustomerComplaintKpi.fromJson(Map<String, dynamic> json) {
    return CustomerComplaintKpi(
      id: json['id']?.toString() ?? '',
      customerName: json['customerName']?.toString() ?? 'Customer',
      restaurantName: json['restaurantName']?.toString() ?? '',
      issueType: json['issueType']?.toString() ?? 'Issue',
      status: json['status']?.toString().toUpperCase() ?? 'OPEN',
      description: json['description']?.toString() ?? '',
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }
}

class CustomerReviewKpi {
  final String id;
  final String reviewerName;
  final String restaurantName;
  final double rating;
  final String feedback;
  final String createdAt;

  CustomerReviewKpi({
    required this.id,
    required this.reviewerName,
    required this.restaurantName,
    required this.rating,
    required this.feedback,
    required this.createdAt,
  });

  factory CustomerReviewKpi.fromJson(Map<String, dynamic> json) {
    return CustomerReviewKpi(
      id: json['id']?.toString() ?? '',
      reviewerName: json['reviewerName']?.toString() ?? 'Reviewer',
      restaurantName: json['restaurantName']?.toString() ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      feedback: json['feedback']?.toString() ?? '',
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }
}
