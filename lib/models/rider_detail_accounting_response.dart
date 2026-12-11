import 'hotel_orders_accounting_response.dart';
import 'rider_accounting.dart';

class RiderPayoutDto {
  final String id;
  final String deliveryPartnerId;
  final String riderName;
  final String riderPhone;
  final double amount;
  final String paymentMode;
  final String? referenceNumber;
  final String? notes;
  final String paidAt;
  final String createdAt;

  RiderPayoutDto({
    required this.id,
    required this.deliveryPartnerId,
    required this.riderName,
    required this.riderPhone,
    required this.amount,
    required this.paymentMode,
    this.referenceNumber,
    this.notes,
    required this.paidAt,
    required this.createdAt,
  });

  factory RiderPayoutDto.fromJson(Map<String, dynamic> json) {
    return RiderPayoutDto(
      id: json['id']?.toString() ?? json['payoutId']?.toString() ?? '',
      deliveryPartnerId: json['deliveryPartnerId']?.toString() ?? '',
      riderName: json['riderName']?.toString() ?? json['name']?.toString() ?? 'Rider',
      riderPhone: json['riderPhone']?.toString() ?? json['phone']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      paymentMode: json['paymentMode']?.toString() ?? 'UPI',
      referenceNumber: json['referenceNumber']?.toString() ?? json['utr']?.toString(),
      notes: json['notes']?.toString(),
      paidAt: json['paidAt']?.toString() ?? json['createdAt']?.toString() ?? '',
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }
}

class AdminRiderAccountingResponse {
  final String deliveryPartnerId;
  final String name;
  final String phone;
  final String cityName;
  final String vehicleNumber;
  final String drivingLicenseNumber;
  final int age;
  final bool active;
  final bool available;
  final double rating;
  final int totalDeliveries;
  final String createdAt;

  final RiderAccountingItem summary;
  final List<HotelOrderItem> orders;
  final List<RiderPayoutDto> payouts;

  final int totalElements;
  final int totalPages;
  final int currentPage;
  final int pageSize;

  AdminRiderAccountingResponse({
    required this.deliveryPartnerId,
    required this.name,
    required this.phone,
    required this.cityName,
    required this.vehicleNumber,
    required this.drivingLicenseNumber,
    this.age = 24,
    this.active = true,
    this.available = true,
    this.rating = 5.0,
    this.totalDeliveries = 0,
    required this.createdAt,
    required this.summary,
    required this.orders,
    required this.payouts,
    this.totalElements = 0,
    this.totalPages = 1,
    this.currentPage = 0,
    this.pageSize = 20,
  });

  factory AdminRiderAccountingResponse.fromJson(Map<String, dynamic> json) {
    RiderAccountingItem summaryObj;
    if (json['summary'] != null && json['summary'] is Map<String, dynamic>) {
      summaryObj = RiderAccountingItem.fromJson(json['summary']);
    } else {
      summaryObj = RiderAccountingItem.fromJson(json);
    }

    List<HotelOrderItem> orderList = [];
    if (json['orders'] != null && json['orders'] is List) {
      orderList = (json['orders'] as List).map((i) => HotelOrderItem.fromJson(i)).toList();
    }

    List<RiderPayoutDto> payoutList = [];
    if (json['payouts'] != null && json['payouts'] is List) {
      payoutList = (json['payouts'] as List).map((i) => RiderPayoutDto.fromJson(i)).toList();
    }

    return AdminRiderAccountingResponse(
      deliveryPartnerId: json['deliveryPartnerId']?.toString() ?? json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? json['riderName']?.toString() ?? 'Rider',
      phone: json['phone']?.toString() ?? json['riderPhone']?.toString() ?? '',
      cityName: json['cityName']?.toString() ?? json['city']?.toString() ?? 'City',
      vehicleNumber: json['vehicleNumber']?.toString() ?? '',
      drivingLicenseNumber: json['drivingLicenseNumber']?.toString() ?? json['dlNumber']?.toString() ?? '',
      age: (json['age'] as num?)?.toInt() ?? 24,
      active: json['active'] as bool? ?? true,
      available: json['available'] as bool? ?? true,
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      totalDeliveries: (json['totalDeliveries'] as num?)?.toInt() ?? orderList.length,
      createdAt: json['createdAt']?.toString() ?? '',
      summary: summaryObj,
      orders: orderList,
      payouts: payoutList,
      totalElements: (json['totalElements'] as num?)?.toInt() ?? orderList.length,
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 1,
      currentPage: (json['currentPage'] as num?)?.toInt() ?? 0,
      pageSize: (json['pageSize'] as num?)?.toInt() ?? 20,
    );
  }
}
