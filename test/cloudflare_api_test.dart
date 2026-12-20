import 'dart:convert';

import 'package:cf_watch_dns/cloudflare_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('loads all zone pages and sends bearer token', () async {
    final seenPages = <String>[];
    final client = MockClient((request) async {
      expect(request.headers['Authorization'], 'Bearer test-token');
      seenPages.add(request.url.queryParameters['page'] ?? '');
      final page = int.parse(seenPages.last);
      return http.Response(
        jsonEncode({
          'success': true,
          'errors': [],
          'result': [
            {'id': 'z$page', 'name': 'example$page.com', 'status': 'active'},
          ],
          'result_info': {'page': page, 'total_pages': 2, 'count': 1},
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final zones = await CloudflareApi('test-token', client: client).listZones();

    expect(seenPages, ['1', '2']);
    expect(zones.map((zone) => zone.name), ['example1.com', 'example2.com']);
  });

  test('checks zone read access with a single lightweight result', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/client/v4/zones');
      expect(request.url.queryParameters['per_page'], '1');
      return http.Response(
        jsonEncode({'success': true, 'errors': [], 'result': []}),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    await CloudflareApi('test-token', client: client).verifyZoneReadAccess();
  });

  test('parses Cloudflare error messages', () async {
    final client = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'success': false,
          'errors': [
            {'code': 1000, 'message': 'Invalid token'},
          ],
        }),
        403,
        headers: {'content-type': 'application/json'},
      );
    });

    expect(
      () => CloudflareApi('bad-token', client: client).verifyToken(),
      throwsA(
        isA<CloudflareException>().having(
          (error) => error.message,
          'message',
          contains('Invalid token'),
        ),
      ),
    );
  });

  test('patch proxied enables automatic TTL when proxying', () async {
    final client = MockClient((request) async {
      expect(request.method, 'PATCH');
      expect(jsonDecode(request.body), {'proxied': true, 'ttl': 1});
      return http.Response(
        jsonEncode({
          'success': true,
          'errors': [],
          'result': {
            'id': 'r1',
            'type': 'A',
            'name': 'www.example.com',
            'content': '203.0.113.10',
            'ttl': 1,
            'proxied': true,
            'proxiable': true,
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final record = await CloudflareApi(
      'test-token',
      client: client,
    ).setProxied('z1', 'r1', true);
    expect(record.proxied, isTrue);
  });

  test('patch proxied off leaves TTL unchanged', () async {
    final client = MockClient((request) async {
      expect(jsonDecode(request.body), {'proxied': false});
      return http.Response(
        jsonEncode({
          'success': true,
          'errors': [],
          'result': {
            'id': 'r1',
            'type': 'A',
            'name': 'www.example.com',
            'content': '203.0.113.10',
            'ttl': 300,
            'proxied': false,
            'proxiable': true,
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final record = await CloudflareApi(
      'test-token',
      client: client,
    ).setProxied('z1', 'r1', false);
    expect(record.ttl, 300);
  });
}
