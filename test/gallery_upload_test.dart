import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:parindey_admin/services/api_service.dart';

void main() {
  test('gallery bytes are uploaded as multipart and the photo URL is resolved',
      () async {
    final bytes = Uint8List.fromList([255, 216, 255, 217]);
    final url = await http.runWithClient(
      () => ApiService().uploadImage(bytes),
      () => MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v1/upload/image');
        expect(request.headers['content-type'], startsWith('multipart/form-data'));
        expect(latin1.decode(request.bodyBytes),
            contains('name="file"; filename="shop-image.jpg"'));
        expect(request.bodyBytes.join(','), contains(bytes.join(',')));
        return http.Response('{"url":"/uploads/shop.jpg"}', 201);
      }),
    );
    expect(url, '${ApiService.baseUrl}/uploads/shop.jpg');
  });
}
