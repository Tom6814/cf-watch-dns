import 'package:cf_watch_dns/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('record name helpers', () {
    test('normalizes root, short and full names', () {
      expect(normalizeRecordName('@', 'example.com'), 'example.com');
      expect(normalizeRecordName('', 'example.com'), 'example.com');
      expect(normalizeRecordName('www', 'example.com'), 'www.example.com');
      expect(
        normalizeRecordName('www.example.com', 'example.com'),
        'www.example.com',
      );
      expect(
        normalizeRecordName('www.example.com.', 'example.com'),
        'www.example.com',
      );
    });

    test('shortens names inside the zone', () {
      expect(shortRecordName('example.com', 'example.com'), '@');
      expect(shortRecordName('www.example.com', 'example.com'), 'www');
      expect(shortRecordName('other.net', 'example.com'), 'other.net');
    });
  });

  group('payloads', () {
    test('builds a standard A payload', () {
      final payload = DnsRecordInput(
        type: 'A',
        name: 'www.example.com',
        content: '203.0.113.10',
        ttl: 300,
        proxied: true,
        comment: 'web',
      ).toPayload();

      expect(payload['type'], 'A');
      expect(payload['content'], '203.0.113.10');
      expect(payload['ttl'], 300);
      expect(payload['proxied'], isTrue);
      expect(payload['comment'], 'web');
    });

    test('does not send proxied for non proxiable records', () {
      final payload = DnsRecordInput(
        type: 'TXT',
        name: 'example.com',
        content: 'hello',
        ttl: 1,
        proxied: true,
      ).toPayload();

      expect(payload.containsKey('proxied'), isFalse);
    });

    test('builds SRV data fields', () {
      final payload = DnsRecordInput(
        type: 'SRV',
        name: '_sip._tcp.example.com',
        ttl: 300,
        priority: 10,
        weight: 20,
        port: 443,
        target: 'sip.example.com',
      ).toPayload();

      expect(payload['data'], {
        'priority': 10,
        'weight': 20,
        'port': 443,
        'target': 'sip.example.com',
      });
      expect(payload.containsKey('content'), isFalse);
    });

    test('builds CAA data fields', () {
      final payload = DnsRecordInput(
        type: 'CAA',
        name: 'example.com',
        ttl: 300,
        caaFlags: 0,
        caaTag: 'issue',
        caaValue: 'letsencrypt.org',
      ).toPayload();

      expect(payload['data'], {
        'flags': 0,
        'tag': 'issue',
        'value': 'letsencrypt.org',
      });
    });
  });

  group('validation', () {
    test('accepts a valid A record', () {
      final error = validateRecordInput(
        DnsRecordInput(
          type: 'A',
          name: 'example.com',
          content: '203.0.113.10',
          ttl: 300,
        ),
      );
      expect(error, isNull);
    });

    test('rejects invalid IPv4', () {
      final error = validateRecordInput(
        DnsRecordInput(
          type: 'A',
          name: 'example.com',
          content: '999.1.1.1',
          ttl: 300,
        ),
      );
      expect(error, contains('IPv4'));
    });

    test('rejects invalid IPv6', () {
      final input = DnsRecordInput(
        type: 'AAAA',
        name: 'example.com',
        content: 'not-an-ipv6-address',
        ttl: 1,
      );

      expect(validateRecordInput(input), contains('IPv6'));
    });

    test('rejects non-automatic TTL when proxied', () {
      final error = validateRecordInput(
        DnsRecordInput(
          type: 'A',
          name: 'example.com',
          content: '203.0.113.10',
          ttl: 300,
          proxied: true,
        ),
      );
      expect(error, contains('TTL'));
    });

    test('accepts enterprise TTL 30 but rejects out-of-range TTL', () {
      DnsRecordInput inputFor(int ttl) => DnsRecordInput(
        type: 'A',
        name: 'example.com',
        content: '203.0.113.10',
        ttl: ttl,
      );

      expect(validateRecordInput(inputFor(30)), isNull);
      expect(validateRecordInput(inputFor(29)), contains('TTL'));
      expect(validateRecordInput(inputFor(86401)), contains('TTL'));
    });

    test('rejects missing MX priority', () {
      final error = validateRecordInput(
        DnsRecordInput(
          type: 'MX',
          name: 'example.com',
          content: 'mx.example.com',
          ttl: 300,
        ),
      );
      expect(error, contains('优先级'));
    });

    test('accepts a valid SRV record', () {
      final error = validateRecordInput(
        DnsRecordInput(
          type: 'SRV',
          name: '_sip._tcp.example.com',
          ttl: 300,
          priority: 1,
          weight: 2,
          port: 443,
          target: 'sip.example.com',
        ),
      );
      expect(error, isNull);
    });
  });

  test('formats TTL labels for watch display', () {
    expect(ttlLabel(1), '自动');
    expect(ttlLabel(60), '1分钟');
    expect(ttlLabel(900), '15分钟');
    expect(ttlLabel(3600), '1小时');
    expect(ttlLabel(43200), '12小时');
  });

  test('parses formatted SRV and CAA content fallbacks', () {
    final srv = parseSrvContent('1 2 443 sip.example.com');
    expect(srv.priority, 1);
    expect(srv.weight, 2);
    expect(srv.port, 443);
    expect(srv.target, 'sip.example.com');

    final caa = parseCaaContent('0 issue "letsencrypt.org"');
    expect(caa.flags, 0);
    expect(caa.tag, 'issue');
    expect(caa.value, 'letsencrypt.org');
  });

  test('parses DNS record data map', () {
    final record = DnsRecord.fromJson({
      'id': 'r1',
      'type': 'SRV',
      'name': '_sip._tcp.example.com',
      'content': '1 2 443 sip.example.com',
      'ttl': 300,
      'proxied': false,
      'proxiable': false,
      'data': {
        'priority': 1,
        'weight': 2,
        'port': 443,
        'target': 'sip.example.com',
      },
    });

    expect(record.displayContent, '1 2 443 sip.example.com');
  });
}
