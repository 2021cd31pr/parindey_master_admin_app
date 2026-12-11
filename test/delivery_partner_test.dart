import 'package:flutter_test/flutter_test.dart';
import 'package:parindey_admin/models/delivery_partner.dart';

void main() {
  DeliveryPartner partner({
    bool active = true,
    bool available = true,
    int activeOrderCount = 0,
    bool settlementBlocked = false,
  }) {
    return DeliveryPartner(
      id: 'rider-1',
      name: 'Rider',
      phone: '9000000000',
      cityId: 'city-1',
      cityName: 'Indore',
      vehicleNumber: 'MP09AB1234',
      drivingLicenseNumber: 'DL123456',
      age: 24,
      active: active,
      available: available,
      rating: 5.0,
      totalDeliveries: 0,
      activeOrderCount: activeOrderCount,
      createdAt: '',
      settlementBlocked: settlementBlocked,
    );
  }

  test('rider is free only when active, online, unblocked, and without an active order', () {
    expect(partner().isFree, isTrue);
    expect(partner(active: false).isFree, isFalse);
    expect(partner(available: false).isFree, isFalse);
    expect(partner(activeOrderCount: 1).isFree, isFalse);
    expect(partner(settlementBlocked: true).isFree, isFalse);
  });

  test(
    'delivery partner reads collection and settlement values from API JSON',
    () {
      final rider = DeliveryPartner.fromJson({
        'id': 'rider-1',
        'name': 'Rider',
        'phone': '9000000000',
        'cityId': 'city-1',
        'cityName': 'Indore',
        'active': false,
        'available': false,
        'activeOrderCount': 0,
        'collectionBalance': 1000.0,
        'settlementThreshold': 1000.0,
        'settlementStatus': 'SETTLEMENT_DUE',
        'settlementBlocked': true,
        'upiId': 'rider@upi',
      });

      expect(rider.upiId, 'rider@upi');
      expect(rider.collectionBalance, 1000.0);
      expect(rider.settlementThreshold, 1000.0);
      expect(rider.settlementStatus, 'SETTLEMENT_DUE');
      expect(rider.settlementBlocked, isTrue);
      expect(rider.isFree, isFalse);
    },
  );
}
