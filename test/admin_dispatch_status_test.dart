import 'package:flutter_test/flutter_test.dart';
import 'package:parindey_admin/models/admin_order.dart';

void main() {
  test('unassigned orders with delivery progress require review', () {
    final inTransit = AdminOrder.fromJson({'status': 'OUT_FOR_DELIVERY'});
    final pickupRecorded = AdminOrder.fromJson({
      'status': 'ACCEPTED',
      'pickedUpAt': '2026-12-08T13:24:58Z',
    });
    final awaitingRider = AdminOrder.fromJson({'status': 'ACCEPTED'});
    final assigned = AdminOrder.fromJson({
      'status': 'OUT_FOR_DELIVERY',
      'deliveryPartnerId': 'rider-1',
    });

    for (final order in [inTransit, pickupRecorded]) {
      expect(order.needsDispatchReview, isTrue);
      expect(order.needsRider, isFalse);
    }
    expect(awaitingRider.needsRider, isTrue);
    expect(assigned.hasRider, isTrue);
    expect(assigned.needsDispatchReview, isFalse);
  });
}
