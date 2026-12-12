import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parindey_admin/models/city.dart';
import 'package:parindey_admin/widgets/add_delivery_partner_dialog.dart';

void main() {
  testWidgets('Add Rider retries loading cities when opened without a city list', (tester) async {
    var requests = 0;
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(splashFactory: NoSplash.splashFactory),
      home: Scaffold(
        body: AddDeliveryPartnerDialog(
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

  testWidgets('Add Rider shows missing private access inside the form', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(splashFactory: NoSplash.splashFactory),
      home: Scaffold(
        body: AddDeliveryPartnerDialog(
          cities: [City(id: 'indore', name: 'Indore', state: 'Madhya Pradesh')],
          loadCities: () async => const [],
          onPartnerCreated: () {},
        ),
      ),
    ));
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

    expect(find.text('Open the private Master Admin shortcut on this PC to register a rider with a UPI ID.'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

}
