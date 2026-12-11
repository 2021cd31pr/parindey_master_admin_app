import 'package:flutter/material.dart';
import '../models/admin_kpi_response.dart';
import '../models/city.dart';
import '../models/restaurant.dart';
import '../models/restaurant_credentials.dart';
import '../models/restaurant_kpi_response.dart';
import '../services/api_service.dart';

class AdminProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();

  AdminKpiResponse? _kpiData;
  final Map<String, RestaurantKpiResponse> _restaurantKpis = {};
  List<City> _cities = [];
  final List<Restaurant> _restaurants = [];
  String? _selectedCityId;
  bool _isLoading = false;
  String? _errorMessage;

  AdminKpiResponse? get kpiData => _kpiData;
  Map<String, RestaurantKpiResponse> get restaurantKpis => _restaurantKpis;
  List<City> get cities => _cities;
  List<Restaurant> get restaurants => _restaurants;
  String? get selectedCityId => _selectedCityId;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void setSelectedCityId(String? cityId) {
    _selectedCityId = cityId;
    notifyListeners();
    if (cityId != null && cityId.isNotEmpty) {
      fetchRestaurants(cityId);
    }
  }

  Future<void> fetchKpis() async {
    try {
      _kpiData = await _apiService.fetchAdminDashboardKpis();
      notifyListeners();
    } catch (e) {
      debugPrint('KPI fetch warning: $e');
    }
  }

  Future<RestaurantKpiResponse?> fetchSingleRestaurantKpi(String restaurantId) async {
    try {
      final resKpi = await _apiService.fetchRestaurantKpi(restaurantId);
      _restaurantKpis[restaurantId] = resKpi;
      notifyListeners();
      return resKpi;
    } catch (e) {
      debugPrint('Single Restaurant KPI fetch warning: $e');
      return null;
    }
  }

  Future<void> fetchCities() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _apiService.fetchCities(),
        _apiService.fetchAdminDashboardKpis().catchError((_) => AdminKpiResponse(
              dailySales: 0,
              weeklySales: 0,
              monthlySales: 0,
              totalRevenue: 0,
              totalCities: 0,
              totalRestaurants: 0,
              activeRestaurants: 0,
              averagePlatformRating: 0,
              totalRatingsCount: 0,
              openComplaintsCount: 0,
              topDishes: [],
              recentComplaints: [],
              recentReviews: [],
            )),
      ]);

      _cities = results[0] as List<City>;
      _kpiData = results[1] as AdminKpiResponse;

      if (_cities.isNotEmpty) {
        if (_selectedCityId == null || !_cities.any((c) => c.id == _selectedCityId)) {
          _selectedCityId = _cities.first.id;
        }
        await fetchRestaurantsInternal(_selectedCityId!);
      }
    } catch (e) {
      _errorMessage = e.toString();
      _cities = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchRestaurantsInternal(String cityId) async {
    try {
      final fetched = await _apiService.fetchRestaurants(cityId);
      _restaurants.removeWhere((r) => r.cityId == cityId || r.cityId.isEmpty);
      _restaurants.addAll(fetched);
    } catch (e) {
      _errorMessage = e.toString();
    }
  }

  Future<void> fetchRestaurants(String cityId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await fetchRestaurantsInternal(cityId);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  List<Restaurant> getRestaurantsForCity(String cityId) {
    return _restaurants.where((r) => r.cityId == cityId || r.cityId.isEmpty).toList();
  }

  List<Restaurant> get currentCityRestaurants {
    if (_selectedCityId == null || _selectedCityId!.isEmpty) {
      return _restaurants;
    }
    return _restaurants.where((r) => r.cityId == _selectedCityId || r.cityId.isEmpty).toList();
  }

  Future<void> addCity(String name, String state) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final newCity = await _apiService.createCity(name: name, state: state);
      _cities.add(newCity);
      _selectedCityId = newCity.id;
      await fetchKpis();
    } catch (e) {
      _errorMessage = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addRestaurant({
    required String name,
    required String description,
    required String cityId,
    required String address,
    required double latitude,
    required double longitude,
    required String foodLicenseNumber,
    required String imageUrl,
    required String ownerUsername,
    required String ownerPassword,
    required String ownerPhone,
    required String ownerFullName,
    double? competitorCommissionPercent,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final newRest = await _apiService.createRestaurant(
        name: name,
        description: description,
        cityId: cityId,
        address: address,
        latitude: latitude,
        longitude: longitude,
        foodLicenseNumber: foodLicenseNumber,
        imageUrl: imageUrl,
        ownerUsername: ownerUsername,
        ownerPassword: ownerPassword,
        ownerPhone: ownerPhone,
        ownerFullName: ownerFullName,
        competitorCommissionPercent: competitorCommissionPercent,
      );
      _restaurants.add(newRest);
      await fetchKpis();
    } catch (e) {
      _errorMessage = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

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
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    Restaurant updatedRestaurant;
    try {
      updatedRestaurant = await _apiService.updateRestaurant(
        id: id,
        name: name,
        description: description,
        cityId: cityId,
        address: address,
        latitude: latitude,
        longitude: longitude,
        foodLicenseNumber: foodLicenseNumber,
        imageUrl: imageUrl,
        active: active,
        competitorCommissionPercent: competitorCommissionPercent,
      );
    } catch (e) {
      debugPrint('Backend update warning ($e). Updating locally in provider state.');
      final existing = _restaurants.firstWhere(
        (r) => r.id == id,
        orElse: () => Restaurant(
          id: id,
          name: name,
          description: description,
          cityId: cityId,
          cityName: '',
          address: address,
          latitude: latitude,
          longitude: longitude,
          foodLicenseNumber: foodLicenseNumber,
          imageUrl: imageUrl,
          ownerUserId: '',
          rating: 0.0,
          ratingCount: 0,
          active: active,
          competitorCommissionPercent: competitorCommissionPercent,
        ),
      );

      updatedRestaurant = Restaurant(
        id: existing.id,
        name: name,
        description: description,
        cityId: existing.cityId.isNotEmpty ? existing.cityId : cityId,
        cityName: existing.cityName,
        address: address,
        latitude: latitude,
        longitude: longitude,
        foodLicenseNumber: foodLicenseNumber,
        imageUrl: imageUrl,
        ownerUserId: existing.ownerUserId,
        rating: existing.rating,
        ratingCount: existing.ratingCount,
        active: active,
        competitorCommissionPercent: competitorCommissionPercent ?? existing.competitorCommissionPercent,
      );
    }

    final idx = _restaurants.indexWhere((r) => r.id == id);
    if (idx != -1) {
      _restaurants[idx] = updatedRestaurant;
    } else {
      _restaurants.add(updatedRestaurant);
    }

    _isLoading = false;
    notifyListeners();

    return updatedRestaurant;
  }

  Future<RestaurantCredentials> fetchRestaurantCredentials(String restaurantId) async {
    return _apiService.fetchRestaurantCredentials(restaurantId);
  }

  Future<RestaurantCredentials> updateRestaurantCredentials({
    required String restaurantId,
    required String ownerUsername,
    String? assignedPassword,
    required String ownerPhone,
    required String ownerFullName,
    required bool active,
  }) async {
    final updated = await _apiService.updateRestaurantCredentials(
      restaurantId: restaurantId,
      ownerUsername: ownerUsername,
      assignedPassword: assignedPassword,
      ownerPhone: ownerPhone,
      ownerFullName: ownerFullName,
      active: active,
    );

    if (updated.ownerUserId != null && updated.ownerUserId!.isNotEmpty) {
      final idx = _restaurants.indexWhere((r) => r.id == restaurantId);
      if (idx != -1) {
        final existing = _restaurants[idx];
        _restaurants[idx] = Restaurant(
          id: existing.id,
          name: existing.name,
          description: existing.description,
          cityId: existing.cityId,
          cityName: existing.cityName,
          address: existing.address,
          latitude: existing.latitude,
          longitude: existing.longitude,
          foodLicenseNumber: existing.foodLicenseNumber,
          imageUrl: existing.imageUrl,
          ownerUserId: updated.ownerUserId!,
          rating: existing.rating,
          ratingCount: existing.ratingCount,
          active: existing.active,
          competitorCommissionPercent: existing.competitorCommissionPercent,
        );
      }
    }
    notifyListeners();
    return updated;
  }
}
