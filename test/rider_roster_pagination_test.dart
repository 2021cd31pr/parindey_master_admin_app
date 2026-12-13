import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:parindey_admin/services/api_service.dart';

void main() {
  test('dispatch loads riders with active orders from later pages', () async {
    final requestedPages = <String?>[];
    final riders = await http.runWithClient(
      () => ApiService().fetchDeliveryPartners(availableOnly: true),
      () => MockClient((request) async {
        final params = request.url.queryParameters;
        requestedPages.add(params['page']);
        expect(request.url.path, '/api/v1/admin/delivery-partners');
        expect(params['availableOnly'], 'true');
        expect(params['size'], '100');
        final entries = params['page'] == '0'
            ? List.generate(100, (i) => {'id': 'free-$i', 'activeOrderCount': 0})
            : [{'id': 'busy-rider', 'activeOrderCount': 2}];
        return http.Response(jsonEncode(entries), 200);
      }),
    );

    expect(requestedPages, ['0', '1']);
    expect(riders, hasLength(101));
    expect(riders.last.id, 'busy-rider');
    expect(riders.last.activeOrderCount, 2);
  });
}
