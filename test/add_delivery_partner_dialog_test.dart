import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parindey_admin/models/city.dart';
import 'package:parindey_admin/models/delivery_partner.dart';
import 'package:parindey_admin/services/api_service.dart';
import 'package:parindey_admin/widgets/add_delivery_partner_dialog.dart';

class _RiderApi extends ApiService {
  String? savedUpiId;

  @override
  Future<DeliveryPartner> createDeliveryPartner({
    required String name,
    required String phone,
    required String cityId,
    required String vehicleNumber,
    required String drivingLicenseNumber,
    required int age,
    String? upiId,
  }) async {
    savedUpiId = upiId;
    return DeliveryPartner.fromJson({'name': name, 'phone': phone, 'cityId': cityId});
  }
}

void main() {
  testWidgets('Add Rider retries loading cities when opened without a city list', (tester) async {
    var requests = 0;
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(splashFactory: NoSplash.splashFactory),
      home: Scaffold(
        body: AddDeliveryPartnerDialog(
          apiService: _RiderApi(),
          cities: const [],
          loadCities: () async {
            if (++requests == 1) throw StateError('City request failed');
            return [
              City(id: 'indore', name: 'Indore', state: 'Madhya Pradesh'),
              City(id: 'shamli', name: 'Shamli', state: 'Uttar Pradesh'),
            ];
          },
          onPartnerCreated: () {},
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Could not load operating cities.'), findsOneWidget);
    await tester.ensureVisible(find.text('Retry'));
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    final dropdown = find.byType(DropdownButtonFormField<String>);
    await tester.ensureVisible(dropdown);
    expect(dropdown, findsOneWidget);
    await tester.tap(dropdown);
    await tester.pumpAndSettle();
    expect(find.text('Shamli'), findsOneWidget);
    expect(requests, 2);
  });

  testWidgets('Add Rider submits the UPI ID directly', (tester) async {
    final api = _RiderApi();
    bool saved = false;
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(splashFactory: NoSplash.splashFactory),
      home: Scaffold(
        body: Builder(builder: (context) => TextButton(
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => AddDeliveryPartnerDialog(
              apiService: api,
              cities: [City(id: 'indore', name: 'Indore', state: 'Madhya Pradesh')],
              loadCities: () async => const [],
              onPartnerCreated: () => saved = true,
            ),
          ),
          child: const Text('Add Rider'),
        )),
      ),
    ));
    await tester.tap(find.text('Add Rider'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    for (final (index, value) in [
      (0, 'Example Rider'),
      (1, '9876501234'),
      (2, 'example@upi'),
      (3, 'MP09AB1234'),
      (4, 'DL090000000'),
    ]) {
      await tester.ensureVisible(fields.at(index));
      await tester.enterText(fields.at(index), value);
    }
    final submit = find.text('Submit & Register');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(api.savedUpiId, 'example@upi');
    expect(saved, isTrue);
    expect(find.byType(AddDeliveryPartnerDialog), findsNothing);
  });
}
