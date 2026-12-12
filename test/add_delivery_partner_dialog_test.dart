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
}
