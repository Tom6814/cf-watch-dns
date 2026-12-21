import 'dart:io';

class CfZone {
  const CfZone({required this.id, required this.name, required this.status});

  final String id;
  final String name;
  final String status;

  factory CfZone.fromJson(Map<String, dynamic> json) => CfZone(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    status: json['status'] as String? ?? '',
  );
}

class DnsRecord {
  const DnsRecord({
    required this.id,
    required this.type,
    required this.name,
    required this.content,
    required this.ttl,
    required this.proxied,
    required this.proxiable,
    this.priority,
    this.comment,
    this.data,
  });

  final String id;
  final String type;
  final String name;
  final String content;
  final int ttl;
  final bool proxied;
  final bool proxiable;
  final int? priority;
  final String? comment;
  final Map<String, dynamic>? data;

  factory DnsRecord.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    return DnsRecord(
      id: json['id'] as String? ?? '',
      type: (json['type'] as String? ?? '').toUpperCase(),
      name: json['name'] as String? ?? '',
      content: json['content'] as String? ?? '',
      ttl: _intValue(json['ttl']) ?? 1,
      proxied: json['proxied'] == true,
      proxiable: json['proxiable'] == true,
      priority: _intValue(json['priority']),
      comment: json['comment'] as String?,
      data: rawData is Map<String, dynamic>
          ? Map<String, dynamic>.from(rawData)
          : rawData is Map
          ? Map<String, dynamic>.from(rawData)
          : null,
    );
  }

  DnsRecord copyWith({
    String? type,
    String? name,
    String? content,
    int? ttl,
    bool? proxied,
    bool? proxiable,
    int? priority,
    String? comment,
    Map<String, dynamic>? data,
  }) {
    return DnsRecord(
      id: id,
      type: type ?? this.type,
      name: name ?? this.name,
      content: content ?? this.content,
      ttl: ttl ?? this.ttl,
      proxied: proxied ?? this.proxied,
      proxiable: proxiable ?? this.proxiable,
      priority: priority ?? this.priority,
      comment: comment ?? this.comment,
      data: data ?? this.data,
    );
  }

  String get displayContent {
    final values = data;
    if (type == 'SRV' && values != null) {
      final p = _intValue(values['priority']) ?? priority ?? 0;
      final weight = _intValue(values['weight']) ?? 0;
      final port = _intValue(values['port']) ?? 0;
      final target = values['target'] as String? ?? content;
      return '$p $weight $port $target';
    }
    if (type == 'CAA' && values != null) {
      final flags = _intValue(values['flags']) ?? 0;
      final tag = values['tag'] as String? ?? '';
      final value = values['value'] as String? ?? content;
      return '$flags $tag "$value"';
    }
    return content;
  }
}

class SrvValues {
  const SrvValues({this.priority, this.weight, this.port, this.target});

  final int? priority;
  final int? weight;
  final int? port;
  final String? target;
}

class CaaValues {
  const CaaValues({this.flags, this.tag, this.value});

  final int? flags;
  final String? tag;
  final String? value;
}

SrvValues parseSrvContent(String content) {
  final parts = content
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.length < 4) return const SrvValues();
  return SrvValues(
    priority: int.tryParse(parts[0]),
    weight: int.tryParse(parts[1]),
    port: int.tryParse(parts[2]),
    target: parts.sublist(3).join(' '),
  );
}

CaaValues parseCaaContent(String content) {
  final match = RegExp(r'^(\d+)\s+(\S+)\s+(.+)$').firstMatch(content.trim());
  if (match == null) return const CaaValues();
  var value = match.group(3) ?? '';
  if (value.length >= 2 && value.startsWith('"') && value.endsWith('"')) {
    value = value.substring(1, value.length - 1);
  }
  return CaaValues(
    flags: int.tryParse(match.group(1) ?? ''),
    tag: match.group(2),
    value: value,
  );
}

class DnsRecordInput {
  const DnsRecordInput({
    required this.type,
    required this.name,
    required this.ttl,
    this.content = '',
    this.proxied = false,
    this.priority,
    this.comment = '',
    this.weight,
    this.port,
    this.target,
    this.caaFlags,
    this.caaTag,
    this.caaValue,
  });

  final String type;
  final String name;
  final String content;
  final int ttl;
  final bool proxied;
  final int? priority;
  final String comment;
  final int? weight;
  final int? port;
  final String? target;
  final int? caaFlags;
  final String? caaTag;
  final String? caaValue;

  bool get canBeProxied => proxiableTypes.contains(type);

  Map<String, dynamic> toPayload() {
    final payload = <String, dynamic>{
      'type': type,
      'name': name,
      'ttl': ttl,
      'comment': comment,
    };

    if (canBeProxied) {
      payload['proxied'] = proxied;
    }

    if (type == 'MX') {
      payload['content'] = content;
      payload['priority'] = priority ?? 0;
    } else if (type == 'SRV') {
      payload['data'] = <String, dynamic>{
        'priority': priority ?? 0,
        'weight': weight ?? 0,
        'port': port ?? 0,
        'target': target ?? '',
      };
    } else if (type == 'CAA') {
      payload['data'] = <String, dynamic>{
        'flags': caaFlags ?? 0,
        'tag': caaTag ?? '',
        'value': caaValue ?? '',
      };
    } else {
      payload['content'] = content;
    }
    return payload;
  }
}

const commonRecordTypes = <String>[
  'A',
  'AAAA',
  'CNAME',
  'TXT',
  'MX',
  'NS',
  'SRV',
  'CAA',
];

const proxiableTypes = <String>{'A', 'AAAA', 'CNAME'};

const ttlChoices = <int>[
  1,
  60,
  120,
  300,
  600,
  900,
  1800,
  3600,
  7200,
  18000,
  43200,
  86400,
];

String ttlLabel(int ttl) {
  if (ttl == 1) return '自动';
  if (ttl % 3600 == 0) return '${ttl ~/ 3600}小时';
  if (ttl % 60 == 0) return '${ttl ~/ 60}分钟';
  return '$ttl秒';
}

String normalizeRecordName(String input, String zoneName) {
  var value = input.trim();
  final zone = zoneName.trim().toLowerCase();
  if (value.isEmpty || value == '@') return zoneName;
  value = value.replaceAll(RegExp(r'\.$'), '');
  if (value.toLowerCase() == zone) return zoneName;
  if (value.toLowerCase().endsWith('.$zone')) return value;
  return '$value.$zoneName';
}

String shortRecordName(String name, String zoneName) {
  final zone = zoneName.trim().toLowerCase();
  final lower = name.toLowerCase();
  if (lower == zone) return '@';
  if (lower.endsWith('.$zone')) {
    return name.substring(0, name.length - zoneName.length - 1);
  }
  return name;
}

int? _intValue(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

String? validateRecordInput(DnsRecordInput input) {
  if (input.name.trim().isEmpty) return '请填写记录名称';
  if (input.name.length > 255) return '记录名称过长';

  switch (input.type) {
    case 'A':
      if (!_isIpv4(input.content)) return 'A 记录需要有效 IPv4 地址';
    case 'AAAA':
      if (InternetAddress.tryParse(input.content.trim())?.type !=
          InternetAddressType.IPv6) {
        return 'AAAA 记录需要有效 IPv6 地址';
      }
    case 'CNAME':
    case 'NS':
      if (!_looksLikeHostname(input.content)) return '请填写有效目标主机名';
    case 'TXT':
      if (input.content.trim().isEmpty) return '请填写 TXT 内容';
    case 'MX':
      if (!_looksLikeHostname(input.content)) return '请填写有效邮件服务器主机名';
      if ((input.priority ?? -1) < 0 || (input.priority ?? 65536) > 65535) {
        return 'MX 优先级需在 0-65535 之间';
      }
    case 'SRV':
      if ((input.priority ?? -1) < 0 || (input.priority ?? 65536) > 65535) {
        return 'SRV 优先级需在 0-65535 之间';
      }
      if ((input.weight ?? -1) < 0 || (input.weight ?? 65536) > 65535) {
        return 'SRV 权重需在 0-65535 之间';
      }
      if ((input.port ?? -1) < 0 || (input.port ?? 65536) > 65535) {
        return 'SRV 端口需在 0-65535 之间';
      }
      if (!_looksLikeHostname(input.target ?? '')) return '请填写有效 SRV 目标';
    case 'CAA':
      if ((input.caaFlags ?? -1) < 0 || (input.caaFlags ?? 256) > 255) {
        return 'CAA Flags 需在 0-255 之间';
      }
      if ((input.caaTag ?? '').trim().isEmpty) return '请填写 CAA Tag';
      if ((input.caaValue ?? '').trim().isEmpty) return '请填写 CAA Value';
    default:
      if (input.content.trim().isEmpty) return '请填写记录内容';
  }

  if (input.ttl != 1 && (input.ttl < 30 || input.ttl > 86400)) {
    return 'TTL 需在 30-86400 秒之间';
  }
  if (input.canBeProxied && input.proxied && input.ttl != 1) {
    return '开启小黄云代理时 TTL 必须为自动';
  }
  return null;
}

bool _isIpv4(String value) {
  final parts = value.trim().split('.');
  if (parts.length != 4) return false;
  for (final part in parts) {
    final n = int.tryParse(part);
    if (n == null || n < 0 || n > 255 || part != n.toString()) return false;
  }
  return true;
}

bool _looksLikeHostname(String value) {
  final host = value.trim().replaceAll(RegExp(r'\.$'), '');
  if (host.isEmpty || host.length > 253 || host.contains(' ')) return false;
  return host
      .split('.')
      .every(
        (part) =>
            part.isNotEmpty &&
            part.length <= 63 &&
            RegExp(r'^[A-Za-z0-9_*-]+$').hasMatch(part),
      );
}
