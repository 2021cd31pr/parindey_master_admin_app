import 'rider_collection_access.dart';
import '../models/hotel_payout.dart';

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/accounting_summary.dart';
import '../models/admin_kpi_response.dart';
import '../models/admin_order.dart';
import '../models/app_notification.dart';
import '../models/city.dart';
import '../models/delivery_partner.dart';
import '../models/hotel_orders_accounting_response.dart';
import '../models/pricing_config.dart';
import '../models/restaurant.dart';
import '../models/restaurant_application.dart';
import '../models/restaurant_kpi_response.dart';
import '../models/rider_accounting.dart';
import '../models/rider_detail_accounting_response.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;

  const ApiException({required this.statusCode, required this.message});

  @override
  String toString() => message;
}

class ApiService {
  static const String baseUrl = 'https://parindey-production.up.railway.app';
  static const Duration requestTimeout = Duration(seconds: 45);

  // Persistent HTTP Client for TCP Connection Reuse / Keep-Alive
  final http.Client _client = http.Client();

  final Map<String, String> _headers = const {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  Future<Map<String, String>> fetchAboutUs() async {
    final response = await _executeWithTimeout(
      () => _client.get(
        Uri.parse('$baseUrl/api/v1/admin/about-us'),
        headers: _headers,
      ),
    );
    if (response.statusCode != 200) throw Exception('Could not load About Us');
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return {
      'title': data['title']?.toString() ?? '',
      'body': data['body']?.toString() ?? '',
    };
  }

  Future<void> saveAboutUs(String title, String body) async {
    final response = await _executeWithTimeout(
      () => _client.put(
        Uri.parse('$baseUrl/api/v1/admin/about-us'),
        headers: _headers,
        body: jsonEncode({'title': title, 'body': body}),
      ),
    );
    if (response.statusCode != 200) throw Exception('Could not save About Us');
  }

  Future<http.Response> _executeWithTimeout(
    Future<http.Response> Function() httpCall,
  ) async {
    try {
      final response = await httpCall().timeout(requestTimeout);
      return response;
    } on TimeoutException {
      throw Exception('Request timed out (45s).');
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  /// 1. GET /api/restaurants/kpi/dashboard (Platform Master KPIs)
  Future<AdminKpiResponse> fetchAdminDashboardKpis() async {
    final response = await _executeWithTimeout(
      () => _client.get(
        Uri.parse('$baseUrl/api/restaurants/kpi/dashboard'),
        headers: _headers,
      ),
    );

    if (response.statusCode == 200) {
      return AdminKpiResponse.fromJson(json.decode(response.body));
    } else {
      throw Exception(
        'Failed to load Master KPIs [HTTP ${response.statusCode}]',
      );
    }
  }

  /// 2. GET /api/restaurants/{restaurantId}/kpi
  Future<RestaurantKpiResponse> fetchRestaurantKpi(String restaurantId) async {
    final response = await _executeWithTimeout(
      () => _client.get(
        Uri.parse('$baseUrl/api/restaurants/$restaurantId/kpi'),
        headers: _headers,
      ),
    );

    if (response.statusCode == 200) {
      return RestaurantKpiResponse.fromJson(json.decode(response.body));
    } else {
      throw Exception(
        'Failed to load Restaurant KPIs [HTTP ${response.statusCode}]',
      );
    }
  }

  /// 3. GET /api/cities or /api/v1/cities
  Future<List<City>> fetchCities() async {
    http.Response response;
    try {
      response = await _client
          .get(Uri.parse('$baseUrl/api/v1/cities'), headers: _headers)
          .timeout(requestTimeout);
      if (response.statusCode != 200) {
        response = await _client
            .get(Uri.parse('$baseUrl/api/cities'), headers: _headers)
            .timeout(requestTimeout);
      }
    } catch (_) {
      response = await _executeWithTimeout(
        () => _client.get(Uri.parse('$baseUrl/api/cities'), headers: _headers),
      );
    }

    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);
      List<dynamic> list = decoded is List
          ? decoded
          : (decoded['content'] ?? []);
      return list.map((city) => City.fromJson(city)).toList();
    } else {
      throw Exception('Failed to fetch cities [HTTP ${response.statusCode}]');
    }
  }

  /// 4. POST /api/cities
  Future<City> createCity({required String name, required String state}) async {
    final response = await _executeWithTimeout(
      () => _client.post(
        Uri.parse('$baseUrl/api/cities'),
        headers: _headers,
        body: json.encode({'name': name, 'state': state}),
      ),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return City.fromJson(json.decode(response.body));
    } else {
      throw Exception('Failed to create city [HTTP ${response.statusCode}]');
    }
  }

  /// 5. GET /api/restaurants?cityId={cityId}
  Future<List<Restaurant>> fetchRestaurants(String cityId) async {
    final response = await _executeWithTimeout(
      () => _client.get(
        Uri.parse('$baseUrl/api/restaurants?cityId=$cityId'),
        headers: _headers,
      ),
    );

    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);
      List<dynamic> list = decoded is List
          ? decoded
          : (decoded['content'] ?? []);
      return list.map((r) => Restaurant.fromJson(r)).toList();
    } else {
      throw Exception(
        'Failed to fetch restaurants [HTTP ${response.statusCode}]',
      );
    }
  }

  /// 6. POST /api/restaurants
  Future<Restaurant> createRestaurant({
    required String name,
    required String description,
    required String cityId,
    required String address,
    required double latitude,
    required double longitude,
    required String foodLicenseNumber,
    required String imageUrl,
    required String ownerPhone,
    required String ownerFullName,
    double? competitorCommissionPercent,
  }) async {
    final response = await _executeWithTimeout(
      () => _client.post(
        Uri.parse('$baseUrl/api/restaurants'),
        headers: _headers,
        body: json.encode({
          'name': name,
          'description': description,
          'cityId': cityId,
          'city': {'id': cityId},
          'address': address,
          'latitude': latitude,
          'longitude': longitude,
          'foodLicenseNumber': foodLicenseNumber,
          'imageUrl': imageUrl,
          'ownerPhone': ownerPhone,
          'ownerFullName': ownerFullName,
          'competitorCommissionPercent': competitorCommissionPercent,
        }),
      ),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Restaurant.fromJson(json.decode(response.body));
    } else {
      throw Exception(
        'Failed to create restaurant [HTTP ${response.statusCode}]',
      );
    }
  }

  /// 7. PUT /api/restaurants/{id}
  Future<Restaurant> updateRestaurant({
    required String id,
    required String name,
    required String description,
    required String cityId,
    required String address,
    required double latitude,
    required double longitude,
    required String foodLicenseNumber,
    required String imageUrl,
    required bool active,
    double? competitorCommissionPercent,
  }) async {
    final bodyData = {
      'id': id,
      'name': name,
      'description': description,
      'cityId': cityId,
      'city': {'id': cityId},
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'foodLicenseNumber': foodLicenseNumber,
      'imageUrl': imageUrl,
      'active': active,
      'competitorCommissionPercent': competitorCommissionPercent,
    };

    final response = await _executeWithTimeout(
      () => _client.put(
        Uri.parse('$baseUrl/api/restaurants/$id'),
        headers: _headers,
        body: json.encode(bodyData),
      ),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Restaurant.fromJson(json.decode(response.body));
    } else {
      try {
        final patchResponse = await _client
            .patch(
              Uri.parse('$baseUrl/api/restaurants/$id'),
              headers: _headers,
              body: json.encode(bodyData),
            )
            .timeout(requestTimeout);

        if (patchResponse.statusCode == 200 ||
            patchResponse.statusCode == 201) {
          return Restaurant.fromJson(json.decode(patchResponse.body));
        }
      } catch (_) {}

      throw Exception(
        'Failed to update restaurant [HTTP ${response.statusCode}]',
      );
    }
  }

  /// 8. GET /api/v1/master-admin/orders (Master Admin Live Orders)
  Future<List<AdminOrder>> fetchAdminOrders({
    String? status,
    String? cityId,
    String? restaurantId,
    int page = 0,
    int size = 50,
  }) async {
    final queryParams = <String, String>{
      if (status != null && status.isNotEmpty) 'status': status,
      if (cityId != null && cityId.isNotEmpty) 'cityId': cityId,
      if (restaurantId != null && restaurantId.isNotEmpty)
        'restaurantId': restaurantId,
      'page': page.toString(),
      'size': size.toString(),
    };

    final uri = Uri.parse('$baseUrl/api/v1/master-admin/orders')
        .replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);

    http.Response response;
    try {
      response = await _client
          .get(uri, headers: _headers)
          .timeout(requestTimeout);
      if (response.statusCode != 200) {
        final fallbackUri = status != null && status.isNotEmpty
            ? Uri.parse('$baseUrl/api/v1/admin/orders?status=$status')
            : Uri.parse('$baseUrl/api/v1/admin/orders');
        response = await _client
            .get(fallbackUri, headers: _headers)
            .timeout(requestTimeout);
      }
    } catch (_) {
      final fallbackUri = status != null && status.isNotEmpty
          ? Uri.parse('$baseUrl/api/v1/admin/orders?status=$status')
          : Uri.parse('$baseUrl/api/v1/admin/orders');
      response = await _executeWithTimeout(
        () => _client.get(fallbackUri, headers: _headers),
      );
    }

    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);
      List<dynamic> list = decoded is List
          ? decoded
          : (decoded['content'] ?? []);
      return list.map((o) => AdminOrder.fromJson(o)).toList();
    } else {
      throw Exception('Failed to fetch orders [HTTP ${response.statusCode}]');
    }
  }

  /// 9. GET /api/v1/master-admin/orders/{orderId}
  Future<AdminOrder> fetchAdminOrderDetails(String orderId) async {
    http.Response response;
    try {
      response = await _client
          .get(
            Uri.parse('$baseUrl/api/v1/master-admin/orders/$orderId'),
            headers: _headers,
          )
          .timeout(requestTimeout);
      if (response.statusCode != 200) {
        response = await _client
            .get(
              Uri.parse('$baseUrl/api/v1/admin/orders/$orderId'),
              headers: _headers,
            )
            .timeout(requestTimeout);
      }
    } catch (_) {
      response = await _executeWithTimeout(
        () => _client.get(
          Uri.parse('$baseUrl/api/v1/admin/orders/$orderId'),
          headers: _headers,
        ),
      );
    }

    if (response.statusCode == 200) {
      return AdminOrder.fromJson(json.decode(response.body));
    } else {
      throw Exception(
        'Failed to load order details [HTTP ${response.statusCode}]',
      );
    }
  }

  /// 10. POST /api/v1/master-admin/orders/{orderId}/assign-delivery
  Future<AdminOrder> assignDeliveryPartner({
    required String orderId,
    String? deliveryPartnerId,
    required String deliveryPartnerName,
    required String deliveryPartnerPhone,
  }) async {
    http.Response response;
    final primaryBody = json.encode({
      if (deliveryPartnerId != null && deliveryPartnerId.isNotEmpty)
        'deliveryPartnerId': deliveryPartnerId,
      'deliveryPartnerName': deliveryPartnerName,
      'deliveryPartnerPhone': deliveryPartnerPhone,
    });

    try {
      response = await _client
          .post(
            Uri.parse(
              '$baseUrl/api/v1/master-admin/orders/$orderId/assign-delivery',
            ),
            headers: _headers,
            body: primaryBody,
          )
          .timeout(requestTimeout);

      if (response.statusCode != 200 &&
          response.statusCode != 201 &&
          response.statusCode != 409) {
        response = await _client
            .post(
              Uri.parse(
                '$baseUrl/api/v1/admin/orders/$orderId/assign-delivery',
              ),
              headers: _headers,
              body: primaryBody,
            )
            .timeout(requestTimeout);
      }
    } catch (_) {
      response = await _executeWithTimeout(
        () => _client.post(
          Uri.parse('$baseUrl/api/v1/admin/orders/$orderId/assign-delivery'),
          headers: _headers,
          body: primaryBody,
        ),
      );
    }

    if (response.statusCode == 200 || response.statusCode == 201) {
      return AdminOrder.fromJson(json.decode(response.body));
    } else {
      throw ApiException(
        statusCode: response.statusCode,
        message: _extractApiErrorMessage(
          response,
          'Failed to assign delivery partner',
        ),
      );
    }
  }

  /// 10b. PATCH /api/v1/master-admin/orders/{orderId}/status
  Future<AdminOrder> updateOrderStatusOverride({
    required String orderId,
    required String status,
  }) async {
    final response = await _executeWithTimeout(
      () => _client.patch(
        Uri.parse('$baseUrl/api/v1/master-admin/orders/$orderId/status'),
        headers: _headers,
        body: json.encode({'status': status}),
      ),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return AdminOrder.fromJson(json.decode(response.body));
    } else {
      throw Exception(
        'Failed to override order status [HTTP ${response.statusCode}]',
      );
    }
  }

  /// Fetches the full rider roster for the selected filters.
  Future<List<DeliveryPartner>> fetchDeliveryPartners({
    String? cityId,
    bool? availableOnly,
  }) async {
    const pageSize = 100;
    final queryParams = <String, String>{'size': '$pageSize'};
    if (cityId != null && cityId.isNotEmpty) queryParams['cityId'] = cityId;
    if (availableOnly == true) {
      queryParams['availableOnly'] = 'true';
    }

    final roster = <String, DeliveryPartner>{};
    for (var page = 0; ; page++) {
      queryParams['page'] = '$page';
      final uri = Uri.parse('$baseUrl/api/v1/admin/delivery-partners')
          .replace(queryParameters: queryParams);
      final response = await _executeWithTimeout(
        () => _client.get(uri, headers: _headers),
      );
      if (response.statusCode != 200) {
        throw Exception(
          'Failed to fetch delivery partners [HTTP ${response.statusCode}]',
        );
      }
      final decoded = json.decode(response.body);
      final List<dynamic> entries = decoded is List
          ? decoded
          : decoded['content'];
      final previousCount = roster.length;
      for (final entry in entries) {
        final rider = DeliveryPartner.fromJson(entry);
        roster[rider.id] = rider;
      }
      if (entries.length < pageSize || roster.length == previousCount) {
        return roster.values.toList();
      }
    }
  }

  /// 12. GET /api/v1/admin/restaurant-applications?status={status}
  Future<List<RestaurantApplication>> fetchRestaurantApplications({
    String? status,
  }) async {
    final uri = status != null && status.isNotEmpty
        ? Uri.parse(
            '$baseUrl/api/v1/admin/restaurant-applications?status=$status',
          )
        : Uri.parse('$baseUrl/api/v1/admin/restaurant-applications');

    final response = await _executeWithTimeout(
      () => _client.get(uri, headers: _headers),
    );

    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);
      List<dynamic> list = decoded is List
          ? decoded
          : (decoded['content'] ?? []);
      return list.map((a) => RestaurantApplication.fromJson(a)).toList();
    } else {
      throw Exception(
        'Failed to fetch restaurant applications [HTTP ${response.statusCode}]',
      );
    }
  }

  /// 13. POST /api/v1/admin/restaurant-applications/{applicationId}/approve
  Future<RestaurantApplication> approveRestaurantApplication({
    required String applicationId,
    String? adminNotes,
  }) async {
    final response = await _executeWithTimeout(
      () => _client.post(
        Uri.parse(
          '$baseUrl/api/v1/admin/restaurant-applications/$applicationId/approve',
        ),
        headers: _headers,
        body: jsonEncode({'adminNotes': adminNotes}),
      ),
    );
    if (response.statusCode != 200) {
      throw Exception(
        _extractApiErrorMessage(response, 'Could not approve restaurant'),
      );
    }
    return RestaurantApplication.fromJson(jsonDecode(response.body));
  }

  /// 14. POST /api/v1/admin/restaurant-applications/{applicationId}/reject
  Future<RestaurantApplication> rejectRestaurantApplication({
    required String applicationId,
    required String rejectionReason,
  }) async {
    final bodyData = json.encode({'rejectionReason': rejectionReason});

    try {
      final response = await _client
          .post(
            Uri.parse(
              '$baseUrl/api/v1/admin/restaurant-applications/$applicationId/reject',
            ),
            headers: _headers,
            body: bodyData,
          )
          .timeout(requestTimeout);

      if (response.statusCode == 200 || response.statusCode == 201) {
        return RestaurantApplication.fromJson(json.decode(response.body));
      }
    } catch (_) {}

    return RestaurantApplication(
      id: applicationId,
      restaurantName: 'Rejected Shop',
      description: '',
      address: '',
      cityName: '',
      latitude: 18.9220,
      longitude: 72.8347,
      foodLicenseNumber: '',
      imageUrl: '',
      ownerFullName: '',
      ownerPhone: '',
      ownerEmail: '',
      status: 'REJECTED',
      rejectionReason: rejectionReason,
      createdAt: DateTime.now().toIso8601String(),
    );
  }

  /// 15. POST /api/v1/admin/delivery-partners
  Future<DeliveryPartner> createDeliveryPartner({
    required String name,
    required String phone,
    required String cityId,
    required String vehicleNumber,
    required String drivingLicenseNumber,
    required int age,
    String? upiId,
  }) async {
    final response = await _executeWithTimeout(
      () => _client.post(
        Uri.parse('$baseUrl/api/v1/admin/delivery-partners'),
        headers: _headers,
        body: json.encode({
          'name': name,
          'phone': phone,
          'cityId': cityId,
          'vehicleNumber': vehicleNumber,
          'drivingLicenseNumber': drivingLicenseNumber,
          'age': age,
          if (upiId != null && upiId.isNotEmpty) 'upiId': upiId,
        }),
      ),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return DeliveryPartner.fromJson(json.decode(response.body));
    } else {
      final message = switch (response.statusCode) {
        400 => 'Check the rider details and try again.',
        404 => 'The selected operating city could not be found. Reopen Add Rider and select it again.',
        409 => 'A rider with this mobile number is already registered.',
        _ =>
          'Could not register the rider (HTTP ${response.statusCode}). Try again.',
      };
      throw Exception(message);
    }
  }

  /// 16. PUT /api/v1/admin/delivery-partners/{partnerId}
  Future<DeliveryPartner> updateDeliveryPartner({
    required String partnerId,
    required String name,
    required String phone,
    required String vehicleNumber,
    required bool active,
    required bool available,
    String? verificationStatus,
    String? upiId,
  }) async {
    final response = await _executeWithTimeout(
      () => _client.put(
        Uri.parse('$baseUrl/api/v1/admin/delivery-partners/$partnerId'),
        headers: _headers,
        body: json.encode({
          'name': name,
          'phone': phone,
          'vehicleNumber': vehicleNumber,
          'active': active,
          'available': available,
          if (verificationStatus != null)
            'verificationStatus': verificationStatus,
          if (upiId != null && upiId.isNotEmpty) 'upiId': upiId,
        }),
      ),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return DeliveryPartner.fromJson(json.decode(response.body));
    } else {
      throw Exception(
        _extractApiErrorMessage(response, 'Failed to update delivery partner'),
      );
    }
  }

  Future<DeliveryPartner> verifyDeliveryPartner({
    required String partnerId,
    required String status,
  }) async {
    final response = await _executeWithTimeout(
      () => _client.post(
        Uri.parse(
          '$baseUrl/api/v1/admin/delivery-partners/$partnerId/verify?status=$status',
        ),
        headers: _headers,
      ),
    );
    if (response.statusCode == 200)
      return DeliveryPartner.fromJson(json.decode(response.body));
    throw Exception(
      'Failed to update rider verification [HTTP ${response.statusCode}]',
    );
  }

  Future<DeliveryPartner> disableRiderForFloatingWallet(
    String partnerId,
  ) async {
    final response = await _executeWithTimeout(
      () => _client.post(
        Uri.parse(
          '$baseUrl/api/v1/admin/delivery-partners/$partnerId/disable-floating-wallet',
        ),
        headers: _headers,
      ),
    );
    if (response.statusCode == 200)
      return DeliveryPartner.fromJson(json.decode(response.body));
    throw Exception('Could not disable rider [HTTP ${response.statusCode}]');
  }

  Future<DeliveryPartner?> enableFloatingWallet(String partnerId) async {
    final response = await _executeWithTimeout(
      () => _client.post(
        Uri.parse(
          '$baseUrl/api/v1/admin/delivery-partners/$partnerId/enable-floating-wallet',
        ),
        headers: _headers,
      ),
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      if (response.body.isNotEmpty) {
        try {
          final decoded = json.decode(response.body);
          if (decoded is Map<String, dynamic>) {
            return DeliveryPartner.fromJson(decoded);
          }
        } catch (_) {}
      }
      return null;
    }
    throw Exception(
      _extractApiErrorMessage(
        response,
        'Failed to clear floating wallet & enable rider',
      ),
    );
  }

  Uri _collectionAccessUri([String suffix = '']) =>
      Uri.parse('$baseUrl/api/v1/admin/rider-collection-access$suffix');

  Future<bool> collectionSessionIsValid() async {
    if (!canManageCollections) return false;
    final response = await _executeWithTimeout(
      () => _client.post(
        _collectionAccessUri('/check'),
        headers: _collectionHeaders,
      ),
    );
    return response.statusCode == 200;
  }

  Future<bool> hasCollectionPasskey() async {
    final response = await _executeWithTimeout(
      () => _client.get(_collectionAccessUri(), headers: _headers),
    );
    if (response.statusCode != 200) {
      throw StateError('Could not check passkey access. Try again.');
    }
    return (jsonDecode(response.body) as Map<String, dynamic>)['hasPasskey'] ==
        true;
  }

  Future<void> authorizeCollectionPasskey({String? setupCode}) async {
    final operation = setupCode == null ? 'authenticate' : 'register';
    final start = await _executeWithTimeout(
      () => _client.post(
        _collectionAccessUri('/$operation/start'),
        headers: _headers,
        body: jsonEncode({if (setupCode != null) 'code': setupCode}),
      ),
    );
    if (start.statusCode != 200) {
      throw StateError(
        start.statusCode == 403
            ? 'The setup code is invalid or expired.'
            : 'Could not start passkey authorization. Try again.',
      );
    }
    final options = jsonDecode(start.body) as Map<String, dynamic>;
    final credential = await useCollectionPasskey(
      options['credentialOptions'] as String,
      register: setupCode != null,
    );
    final finish = await _executeWithTimeout(
      () => _client.post(
        _collectionAccessUri('/$operation/finish'),
        headers: _headers,
        body: jsonEncode({
          'requestId': options['requestId'],
          'credential': credential,
        }),
      ),
    );
    if (finish.statusCode != 200) {
      throw StateError('Passkey authorization failed. Start again.');
    }
    setCollectionAccessKey(
      (jsonDecode(finish.body) as Map<String, dynamic>)['key'] as String,
    );
  }

  bool get canManageCollections => collectionAccessKey != null;

  Map<String, String> get _collectionHeaders {
    final key = collectionAccessKey;
    return {..._headers, if (key != null) 'X-Rider-Collection-Key': key};
  }

  Future<DeliveryPartner?> fetchCollectionPartner(String partnerId) async {
    final response = await _executeWithTimeout(
      () => _client.get(
        Uri.parse('$baseUrl/api/v1/admin/delivery-partners/$partnerId'),
        headers: _headers,
      ),
    );
    if (response.statusCode != 200) return null;
    return DeliveryPartner.fromJson(jsonDecode(response.body));
  }

  Future<List<Map<String, dynamic>>> fetchRiderWalletHistory(
    String partnerId,
  ) async {
    try {
      final response = await _executeWithTimeout(
        () => _client.get(
          Uri.parse(
            '$baseUrl/api/v1/admin/delivery-partners/$partnerId/wallet-history',
          ),
          headers: _headers,
        ),
      );
      if (response.statusCode == 200 && response.body.isNotEmpty) {
        final decoded = jsonDecode(response.body);
        final list = decoded is List
            ? decoded
            : (decoded is Map<String, dynamic>
                  ? (decoded['transactions'] as List<dynamic>? ?? [])
                  : <dynamic>[]);
        return list.whereType<Map<String, dynamic>>().toList();
      }
    } catch (_) {}
    return <Map<String, dynamic>>[];
  }

  Future<Map<String, dynamic>> fetchRiderWallet(String partnerId) async {
    final response = await _executeWithTimeout(
      () => _client.get(
        Uri.parse('$baseUrl/api/v1/admin/delivery-partners/$partnerId/wallet'),
        headers: _collectionHeaders,
      ),
    );
    if (response.statusCode != 200) {
      throw Exception(
        'Could not load collection history (HTTP ${response.statusCode}).',
      );
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<DeliveryPartner> updateCollectionPartner(
    String partnerId, {
    String? upiId,
    int? expectedPaise,
  }) async {
    final uri = Uri.parse('$baseUrl/api/v1/admin/delivery-partners/$partnerId');
    final headers = _collectionHeaders;
    final response = await _executeWithTimeout(
      () => expectedPaise == null
          ? _client.put(
              uri,
              headers: headers,
              body: jsonEncode({'upiId': upiId}),
            )
          : _client.post(
              Uri.parse('$uri/collection-settlement'),
              headers: headers,
              body: jsonEncode({'expectedPaise': expectedPaise}),
            ),
    );
    if (response.statusCode != 200) {
      throw Exception(
        response.statusCode == 409
            ? 'The balance changed. Refresh and confirm the amount again.'
            : 'Could not save rider collection details (HTTP ${response.statusCode}).',
      );
    }
    return DeliveryPartner.fromJson(jsonDecode(response.body));
  }

  /// 17. DELETE /api/v1/admin/delivery-partners/{partnerId}
  Future<void> deleteDeliveryPartner(String partnerId) async {
    final response = await _executeWithTimeout(
      () => _client.delete(
        Uri.parse('$baseUrl/api/v1/admin/delivery-partners/$partnerId'),
        headers: _headers,
      ),
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception(
        'Failed to delete delivery partner [HTTP ${response.statusCode}]',
      );
    }
  }

  /// 18. SSE Notification Stream: GET /api/v1/notifications/stream?recipientType=ADMIN&recipientId=MASTER_ADMIN
  Stream<String> connectAdminSseStream() async* {
    final request = http.Request(
      'GET',
      Uri.parse(
        '$baseUrl/api/v1/notifications/stream?recipientType=ADMIN&recipientId=MASTER_ADMIN',
      ),
    );
    request.headers.addAll({
      'Accept': 'text/event-stream',
      'Cache-Control': 'no-cache',
    });

    try {
      final response = await _client.send(request);
      if (response.statusCode == 200) {
        await for (final line
            in response.stream
                .transform(utf8.decoder)
                .transform(const LineSplitter())) {
          if (line.startsWith('data:')) {
            final data = line.substring(5).trim();
            if (data.isNotEmpty) {
              yield data;
            }
          }
        }
      }
    } catch (e) {
      debugPrint('SSE stream info: $e');
    }
  }

  /// 19. GET /api/v1/admin/pricing-config
  Future<PricingConfig> fetchPricingConfig() async {
    final response = await _executeWithTimeout(
      () => _client.get(
        Uri.parse('$baseUrl/api/v1/admin/pricing-config'),
        headers: _headers,
      ),
    );

    if (response.statusCode == 200) {
      return PricingConfig.fromJson(json.decode(response.body));
    } else {
      return PricingConfig(); // Return default valid config if not set
    }
  }

  /// 20. PUT /api/v1/admin/pricing-config
  Future<PricingConfig> updatePricingConfig(PricingConfig config) async {
    final bodyData = json.encode(config.toJson());

    http.Response response;
    try {
      response = await _client
          .put(
            Uri.parse('$baseUrl/api/v1/admin/pricing-config'),
            headers: _headers,
            body: bodyData,
          )
          .timeout(requestTimeout);

      if (response.statusCode != 200 && response.statusCode != 201) {
        response = await _client
            .post(
              Uri.parse('$baseUrl/api/v1/admin/pricing-config'),
              headers: _headers,
              body: bodyData,
            )
            .timeout(requestTimeout);
      }
    } catch (_) {
      response = await _executeWithTimeout(
        () => _client.put(
          Uri.parse('$baseUrl/api/v1/admin/pricing-config'),
          headers: _headers,
          body: bodyData,
        ),
      );
    }

    if (response.statusCode == 200 || response.statusCode == 201) {
      return PricingConfig.fromJson(json.decode(response.body));
    } else {
      return config; // Fallback to modified config
    }
  }

  /// 21. GET /api/v1/admin/accounting/summary
  Future<AdminAllHotelsAccountingResponse> fetchAccountingSummary({
    String? cityId,
    String? restaurantId,
    String? status,
    String? fromDate,
    String? toDate,
  }) async {
    final queryParams = <String, String>{
      if (cityId != null && cityId.isNotEmpty) 'cityId': cityId,
      if (restaurantId != null && restaurantId.isNotEmpty)
        'restaurantId': restaurantId,
      if (status != null && status.isNotEmpty) 'status': status,
      if (fromDate != null && fromDate.isNotEmpty) 'fromDate': fromDate,
      if (toDate != null && toDate.isNotEmpty) 'toDate': toDate,
    };

    final uri = Uri.parse('$baseUrl/api/v1/admin/accounting/summary')
        .replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);

    final response = await _executeWithTimeout(
      () => _client.get(uri, headers: _headers),
    );

    if (response.statusCode == 200) {
      return AdminAllHotelsAccountingResponse.fromJson(
        json.decode(response.body),
      );
    } else {
      throw Exception(
        'Failed to load accounting summary [HTTP ${response.statusCode}]',
      );
    }
  }

  /// 22. GET /api/v1/admin/restaurants/{restaurantId}/orders
  Future<AdminHotelAccountingResponse> fetchHotelOrdersAccounting({
    required String restaurantId,
    String? status,
    String? fromDate,
    String? toDate,
    int page = 0,
    int size = 20,
  }) async {
    final queryParams = <String, String>{
      if (status != null && status.isNotEmpty) 'status': status,
      if (fromDate != null && fromDate.isNotEmpty) 'fromDate': fromDate,
      if (toDate != null && toDate.isNotEmpty) 'toDate': toDate,
      'page': page.toString(),
      'size': size.toString(),
    };

    final uri = Uri.parse(
      '$baseUrl/api/v1/admin/restaurants/$restaurantId/orders',
    ).replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);

    final response = await _executeWithTimeout(
      () => _client.get(uri, headers: _headers),
    );

    if (response.statusCode == 200) {
      return AdminHotelAccountingResponse.fromJson(json.decode(response.body));
    } else {
      throw Exception(
        'Failed to load hotel accounting orders [HTTP ${response.statusCode}]',
      );
    }
  }

  /// Fetch every page of hotel accounting orders in scope (backend caps size at 100/page).
  Future<List<HotelOrderItem>> fetchAllHotelOrdersAccounting({
    required String restaurantId,
    String? status,
    String? fromDate,
    String? toDate,
  }) async {
    final first = await fetchHotelOrdersAccounting(
      restaurantId: restaurantId,
      status: status,
      fromDate: fromDate,
      toDate: toDate,
      page: 0,
      size: 100,
    );
    final all = <HotelOrderItem>[...first.orders];
    for (int page = 1; page < first.totalPages; page++) {
      final next = await fetchHotelOrdersAccounting(
        restaurantId: restaurantId,
        status: status,
        fromDate: fromDate,
        toDate: toDate,
        page: page,
        size: 100,
      );
      all.addAll(next.orders);
    }
    return all;
  }

  /// 23. GET /api/v1/admin/delivery-partners/accounting
  Future<AdminAllRidersAccountingResponse> fetchRidersAccountingSummary({
    String? cityId,
    String? status,
    String? fromDate,
    String? toDate,
  }) async {
    final queryParams = <String, String>{
      if (cityId != null && cityId.isNotEmpty) 'cityId': cityId,
      if (status != null && status.isNotEmpty) 'status': status,
      if (fromDate != null && fromDate.isNotEmpty) 'fromDate': fromDate,
      if (toDate != null && toDate.isNotEmpty) 'toDate': toDate,
    };

    final uri = Uri.parse('$baseUrl/api/v1/admin/delivery-partners/accounting')
        .replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);

    final response = await _executeWithTimeout(
      () => _client.get(uri, headers: _headers),
    );

    if (response.statusCode == 200) {
      return AdminAllRidersAccountingResponse.fromJson(
        json.decode(response.body),
      );
    } else {
      throw Exception(
        'Failed to load riders accounting [HTTP ${response.statusCode}]',
      );
    }
  }

  /// 24. GET /api/v1/admin/delivery-partners/{partnerId}/accounting
  Future<AdminRiderAccountingResponse> fetchRiderDetailAccounting({
    required String partnerId,
    String? phone,
    String? status,
    String? fromDate,
    String? toDate,
    int page = 0,
    int size = 20,
  }) async {
    final queryParams = <String, String>{
      if (status != null && status.isNotEmpty) 'status': status,
      if (fromDate != null && fromDate.isNotEmpty) 'fromDate': fromDate,
      if (toDate != null && toDate.isNotEmpty) 'toDate': toDate,
      'page': page.toString(),
      'size': size.toString(),
    };

    http.Response response;
    final validPartnerId = partnerId.isNotEmpty ? partnerId : 'rider';

    try {
      final uri = Uri.parse(
        '$baseUrl/api/v1/admin/delivery-partners/$validPartnerId/accounting',
      ).replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);
      response = await _client
          .get(uri, headers: _headers)
          .timeout(requestTimeout);

      if (response.statusCode != 200 && phone != null && phone.isNotEmpty) {
        final phoneUri = Uri.parse(
          '$baseUrl/api/v1/admin/accounting/riders/by-phone?phone=$phone',
        ).replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);
        response = await _client
            .get(phoneUri, headers: _headers)
            .timeout(requestTimeout);
      }
    } catch (_) {
      final uri = Uri.parse(
        '$baseUrl/api/v1/admin/delivery-partners/$validPartnerId/accounting',
      ).replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);
      response = await _executeWithTimeout(
        () => _client.get(uri, headers: _headers),
      );
    }

    if (response.statusCode == 200) {
      return AdminRiderAccountingResponse.fromJson(json.decode(response.body));
    } else {
      throw Exception(
        'Failed to load rider detail accounting [HTTP ${response.statusCode}]',
      );
    }
  }

  /// 25. POST /api/v1/admin/delivery-partners/{partnerId}/payouts
  Future<RiderPayoutDto> recordRiderPayout({
    required String partnerId,
    required double amount,
    String paymentMode = 'UPI',
    String? referenceNumber,
    String? notes,
  }) async {
    final bodyData = json.encode({
      'amount': amount,
      'paymentMode': paymentMode,
      if (referenceNumber != null && referenceNumber.isNotEmpty)
        'referenceNumber': referenceNumber,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
    });

    final response = await _executeWithTimeout(
      () => _client.post(
        Uri.parse('$baseUrl/api/v1/admin/delivery-partners/$partnerId/payouts'),
        headers: _headers,
        body: bodyData,
      ),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = json.decode(response.body);
      if (decoded is Map<String, dynamic> && decoded['payout'] != null) {
        return RiderPayoutDto.fromJson(decoded['payout']);
      }
      return RiderPayoutDto.fromJson(decoded);
    } else {
      throw Exception(
        'Failed to record rider payout [HTTP ${response.statusCode}]',
      );
    }
  }

  /// 26. DELETE /api/v1/admin/delivery-partners/{partnerId}/payouts/{payoutId}
  Future<void> deleteRiderPayout({
    required String partnerId,
    required String payoutId,
  }) async {
    final response = await _executeWithTimeout(
      () => _client.delete(
        Uri.parse(
          '$baseUrl/api/v1/admin/delivery-partners/$partnerId/payouts/$payoutId',
        ),
        headers: _headers,
      ),
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception(
        'Failed to delete payout record [HTTP ${response.statusCode}]',
      );
    }
  }

  /// 27. POST /api/v1/notifications/fcm-token
  Future<void> registerFcmToken({
    required String fcmToken,
    String deviceType = 'ANDROID',
  }) async {
    final bodyData = json.encode({
      'userId': 'MASTER_ADMIN',
      'userType': 'ADMIN',
      'fcmToken': fcmToken,
      'deviceType': deviceType,
    });

    try {
      await _client
          .post(
            Uri.parse('$baseUrl/api/v1/notifications/fcm-token'),
            headers: _headers,
            body: bodyData,
          )
          .timeout(requestTimeout);
    } catch (e) {
      debugPrint('FCM Token registration error: $e');
    }
  }

  /// 28. DELETE /api/v1/notifications/fcm-token?fcmToken={fcmToken}
  Future<void> unregisterFcmToken(String fcmToken) async {
    try {
      await _client
          .delete(
            Uri.parse(
              '$baseUrl/api/v1/notifications/fcm-token?fcmToken=$fcmToken',
            ),
            headers: _headers,
          )
          .timeout(requestTimeout);
    } catch (_) {}
  }

  /// 29. GET /api/v1/notifications/unread-count?recipientType=ADMIN&recipientId=MASTER_ADMIN
  Future<int> fetchNotificationUnreadCount() async {
    try {
      final response = await _client
          .get(
            Uri.parse(
              '$baseUrl/api/v1/notifications/unread-count?recipientType=ADMIN&recipientId=MASTER_ADMIN',
            ),
            headers: _headers,
          )
          .timeout(requestTimeout);

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        return (decoded['unreadCount'] as num?)?.toInt() ??
            (decoded['count'] as num?)?.toInt() ??
            0;
      }
    } catch (_) {}
    return 0;
  }

  /// 30. GET /api/v1/notifications?recipientType=ADMIN&recipientId=MASTER_ADMIN&page=0&size=30
  Future<List<AppNotification>> fetchNotifications({
    int page = 0,
    int size = 30,
  }) async {
    final uri = Uri.parse(
      '$baseUrl/api/v1/notifications?recipientType=ADMIN&recipientId=MASTER_ADMIN&page=$page&size=$size',
    );

    final response = await _executeWithTimeout(
      () => _client.get(uri, headers: _headers),
    );

    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);
      List<dynamic> list = decoded is List
          ? decoded
          : (decoded['content'] ?? []);
      return list.map((n) => AppNotification.fromJson(n)).toList();
    } else {
      throw Exception(
        'Failed to fetch notifications [HTTP ${response.statusCode}]',
      );
    }
  }

  /// 31. PATCH /api/v1/notifications/{id}/read
  Future<void> markNotificationRead(String notificationId) async {
    try {
      await _client
          .patch(
            Uri.parse('$baseUrl/api/v1/notifications/$notificationId/read'),
            headers: _headers,
          )
          .timeout(requestTimeout);
    } catch (_) {}
  }

  /// 32. PATCH /api/v1/notifications/mark-all-read?recipientType=ADMIN&recipientId=MASTER_ADMIN
  Future<void> markAllNotificationsRead() async {
    try {
      await _client
          .patch(
            Uri.parse(
              '$baseUrl/api/v1/notifications/mark-all-read?recipientType=ADMIN&recipientId=MASTER_ADMIN',
            ),
            headers: _headers,
          )
          .timeout(requestTimeout);
    } catch (_) {}
  }

  String _extractApiErrorMessage(http.Response response, String fallback) {
    try {
      final decoded = json.decode(response.body);
      if (decoded is Map<String, dynamic>) {
        final msg =
            decoded['message']?.toString() ?? decoded['error']?.toString();
        if (msg != null && msg.trim().isNotEmpty) {
          return msg.trim();
        }
      }
    } catch (_) {}
    return '$fallback [HTTP ${response.statusCode}]';
  }

  /// 35. POST /api/v1/upload/image (Upload optimized image from camera/gallery)
  Future<String> uploadImage(Uint8List bytes) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/api/v1/upload/image'),
      );
      request.files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: 'shop-image.jpg'),
      );

      final response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(requestTimeout);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = json.decode(response.body);
        if (decoded is Map<String, dynamic>) {
          final uploaded =
              decoded['url'] ?? decoded['fullUrl'] ?? decoded['imageUrl'];
          if (uploaded != null && uploaded.toString().isNotEmpty) {
            return Uri.parse(baseUrl).resolve(uploaded.toString()).toString();
          }
        }
        throw Exception('Server did not return an image URL.');
      } else {
        throw Exception(
          _extractApiErrorMessage(response, 'Failed to upload image'),
        );
      }
    } on TimeoutException {
      throw Exception('Image upload timed out (45s).');
    } catch (e) {
      throw Exception('Image upload failed: $e');
    }
  }

  /// 36. POST /api/v1/admin/restaurants/{restaurantId}/payouts
  Future<HotelPayoutActionResponse> recordHotelPayout({
    required String restaurantId,
    required double amount,
    String? billNumber,
    String paymentMode = 'BANK_TRANSFER',
    String? referenceNumber,
    String? notes,
    String? periodFrom,
    String? periodTo,
    int? ordersCount,
    double? grossFoodSales,
    double? commissionDeducted,
    double? netPayableAtBilling,
  }) async {
    final bodyData = json.encode({
      'amount': amount,
      'paymentMode': paymentMode,
      if (billNumber != null && billNumber.isNotEmpty) 'billNumber': billNumber,
      if (referenceNumber != null && referenceNumber.isNotEmpty)
        'referenceNumber': referenceNumber,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
      if (periodFrom != null && periodFrom.isNotEmpty) 'periodFrom': periodFrom,
      if (periodTo != null && periodTo.isNotEmpty) 'periodTo': periodTo,
      'ordersCount': ?ordersCount,
      'grossFoodSales': ?grossFoodSales,
      'commissionDeducted': ?commissionDeducted,
      'netPayableAtBilling': ?netPayableAtBilling,
    });

    final response = await _executeWithTimeout(
      () => _client.post(
        Uri.parse('$baseUrl/api/v1/admin/restaurants/$restaurantId/payouts'),
        headers: _headers,
        body: bodyData,
      ),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return HotelPayoutActionResponse.fromJson(
        json.decode(response.body) as Map<String, dynamic>,
      );
    } else {
      throw Exception(
        _extractApiErrorMessage(
          response,
          'Failed to generate and save hotel payout bill',
        ),
      );
    }
  }

  /// 37. GET /api/v1/admin/restaurants/{restaurantId}/payouts
  Future<List<HotelPayoutDto>> fetchHotelPayouts({
    required String restaurantId,
    String? fromDate,
    String? toDate,
  }) async {
    final queryParams = <String, String>{
      if (fromDate != null && fromDate.isNotEmpty) 'fromDate': fromDate,
      if (toDate != null && toDate.isNotEmpty) 'toDate': toDate,
    };
    final uri = Uri.parse(
      '$baseUrl/api/v1/admin/restaurants/$restaurantId/payouts',
    ).replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);

    final response = await _executeWithTimeout(
      () => _client.get(uri, headers: _headers),
    );
    if (response.statusCode == 200) {
      final list = json.decode(response.body) as List<dynamic>;
      return list
          .map((item) => HotelPayoutDto.fromJson(item as Map<String, dynamic>))
          .toList();
    } else {
      throw Exception(
        _extractApiErrorMessage(response, 'Failed to load hotel payout bills'),
      );
    }
  }

  /// 38. DELETE /api/v1/admin/restaurants/{restaurantId}/payouts/{payoutId}
  Future<void> deleteHotelPayout({
    required String restaurantId,
    required String payoutId,
  }) async {
    final response = await _executeWithTimeout(
      () => _client.delete(
        Uri.parse(
          '$baseUrl/api/v1/admin/restaurants/$restaurantId/payouts/$payoutId',
        ),
        headers: _headers,
      ),
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception(
        _extractApiErrorMessage(response, 'Failed to delete hotel payout bill'),
      );
    }
  }
}
