import 'package:material_ui/material_ui.dart';

import 'cloudflare_api.dart';
import 'models.dart';
import 'pages/zones_page.dart';
import 'theme.dart';

void main() {
  runApp(const CfWatchPreviewApp());
}

class CfWatchPreviewApp extends StatelessWidget {
  const CfWatchPreviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CF Watch DNS Preview',
      debugShowCheckedModeBanner: false,
      theme: buildWatchTheme(),
      home: ZonesPage(api: PreviewApi(), onSignOut: () {}),
    );
  }
}

class PreviewApi extends CloudflareApi {
  PreviewApi() : super('preview');

  final zones = [
    const CfZone(id: 'z1', name: 'silverwhale.dev', status: 'active'),
    const CfZone(
      id: 'z2',
      name: 'very-long-watch-domain.example.com',
      status: 'pending',
    ),
  ];

  final records = <DnsRecord>[
    const DnsRecord(
      id: 'r1',
      type: 'A',
      name: 'silverwhale.dev',
      content: '203.0.113.10',
      ttl: 1,
      proxied: true,
      proxiable: true,
      comment: '主站',
    ),
    const DnsRecord(
      id: 'r2',
      type: 'AAAA',
      name: 'www.silverwhale.dev',
      content: '2001:db8::10',
      ttl: 300,
      proxied: false,
      proxiable: true,
    ),
    const DnsRecord(
      id: 'r3',
      type: 'TXT',
      name: 'silverwhale.dev',
      content: 'v=spf1 include:example.com ~all',
      ttl: 300,
      proxied: false,
      proxiable: false,
      comment: '邮箱反垃圾',
    ),
    const DnsRecord(
      id: 'r4',
      type: 'MX',
      name: 'silverwhale.dev',
      content: 'mx.example.com',
      ttl: 3600,
      proxied: false,
      proxiable: false,
      priority: 10,
    ),
  ];

  @override
  Future<List<CfZone>> listZones() async => zones;

  @override
  Future<List<DnsRecord>> listDnsRecords(String zoneId) async => records;

  @override
  Future<DnsRecord> createDnsRecord(String zoneId, DnsRecordInput input) async {
    final record = _recordFromInput(input, 'r${records.length + 1}');
    records.add(record);
    return record;
  }

  @override
  Future<DnsRecord> updateDnsRecord(
    String zoneId,
    String recordId,
    DnsRecordInput input,
  ) async {
    final index = records.indexWhere((record) => record.id == recordId);
    final existing = records[index];
    final updated = _recordFromInput(
      input,
      recordId,
      proxiable: existing.proxiable,
    );
    records[index] = updated;
    return updated;
  }

  @override
  Future<DnsRecord> setProxied(
    String zoneId,
    String recordId,
    bool proxied,
  ) async {
    final index = records.indexWhere((record) => record.id == recordId);
    records[index] = records[index].copyWith(
      proxied: proxied,
      ttl: proxied ? 1 : records[index].ttl,
    );
    return records[index];
  }

  @override
  Future<void> deleteDnsRecord(String zoneId, String recordId) async {
    records.removeWhere((record) => record.id == recordId);
  }

  DnsRecord _recordFromInput(
    DnsRecordInput input,
    String id, {
    bool? proxiable,
  }) {
    return DnsRecord(
      id: id,
      type: input.type,
      name: input.name,
      content: input.type == 'SRV'
          ? '${input.priority} ${input.weight} ${input.port} ${input.target}'
          : input.type == 'CAA'
          ? '${input.caaFlags} ${input.caaTag} "${input.caaValue}"'
          : input.content,
      ttl: input.ttl,
      proxied: input.proxied,
      proxiable: proxiable ?? proxiableTypes.contains(input.type),
      priority: input.priority,
      comment: input.comment,
      data: input.type == 'SRV'
          ? {
              'priority': input.priority,
              'weight': input.weight,
              'port': input.port,
              'target': input.target,
            }
          : input.type == 'CAA'
          ? {
              'flags': input.caaFlags,
              'tag': input.caaTag,
              'value': input.caaValue,
            }
          : null,
    );
  }
}
