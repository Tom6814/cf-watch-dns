import 'package:cf_watch_dns/cloudflare_api.dart';
import 'package:cf_watch_dns/models.dart';
import 'package:cf_watch_dns/pages/records_page.dart';
import 'package:cf_watch_dns/pages/token_page.dart';
import 'package:cf_watch_dns/pages/zones_page.dart';
import 'package:cf_watch_dns/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class FakeApi extends CloudflareApi {
  FakeApi() : super('fake');

  final zones = [
    const CfZone(id: 'z1', name: 'example.com', status: 'active'),
    const CfZone(
      id: 'z2',
      name: 'very-long-domain-name.example.net',
      status: 'pending',
    ),
  ];

  final records = [
    const DnsRecord(
      id: 'r1',
      type: 'A',
      name: 'www.example.com',
      content: '203.0.113.10',
      ttl: 1,
      proxied: true,
      proxiable: true,
      comment: '主站',
    ),
    const DnsRecord(
      id: 'r2',
      type: 'TXT',
      name: 'example.com',
      content: 'v=spf1 include:example.com ~all',
      ttl: 300,
      proxied: false,
      proxiable: false,
    ),
  ];

  @override
  Future<List<CfZone>> listZones() async => zones;

  @override
  Future<List<DnsRecord>> listDnsRecords(String zoneId) async => records;
}

void main() {
  Future<void> pumpAt(
    WidgetTester tester,
    Widget child, {
    double pixelRatio = 1,
  }) async {
    tester.view.physicalSize = const Size(408, 502);
    tester.view.devicePixelRatio = pixelRatio;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme: buildWatchTheme(), home: child));
    await tester.pumpAndSettle();
  }

  testWidgets('token page keeps primary action visible at watch size', (
    tester,
  ) async {
    await pumpAt(tester, TokenPage(onTokenAccepted: (_) {}));
    expect(find.text('验证并进入'), findsOneWidget);
    expect(find.text('粘贴 Token'), findsOneWidget);
  });

  testWidgets('zones page lays out at 408 logical width', (tester) async {
    await pumpAt(tester, ZonesPage(api: FakeApi(), onSignOut: () {}));
    expect(find.text('example.com'), findsOneWidget);
    expect(find.text('very-long-domain-name.example.net'), findsOneWidget);
  });

  testWidgets('records page lays out at 408 logical width', (tester) async {
    final zone = const CfZone(id: 'z1', name: 'example.com', status: 'active');
    await pumpAt(tester, RecordsPage(api: FakeApi(), zone: zone));
    expect(find.text('www'), findsOneWidget);
    expect(find.text('添加 DNS 记录'), findsOneWidget);
  });

  testWidgets('records page switches to compact layout at high density', (
    tester,
  ) async {
    final zone = const CfZone(id: 'z1', name: 'example.com', status: 'active');
    await pumpAt(
      tester,
      RecordsPage(api: FakeApi(), zone: zone),
      pixelRatio: 1.6,
    );
    expect(find.text('www'), findsOneWidget);
    expect(find.text('添加 DNS 记录'), findsOneWidget);
  });
}
