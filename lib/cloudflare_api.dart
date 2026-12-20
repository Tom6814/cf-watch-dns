import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'models.dart';

class CloudflareException implements Exception {
  const CloudflareException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class CloudflareApi {
  CloudflareApi(this.token, {http.Client? client})
    : _client = client ?? http.Client();

  static const _host = 'api.cloudflare.com';
  static const _basePath = '/client/v4';

  final String token;
  final http.Client _client;

  Future<bool> verifyToken() async {
    await _request('GET', '/user/tokens/verify');
    return true;
  }

  Future<void> verifyZoneReadAccess() async {
    await _request(
      'GET',
      '/zones',
      queryParameters: {'per_page': '1'},
      envelope: true,
    );
  }

  Future<List<CfZone>> listZones() async {
    return _paged<CfZone>(
      '/zones',
      CfZone.fromJson,
      queryParameters: {'per_page': '50'},
    );
  }

  Future<List<DnsRecord>> listDnsRecords(String zoneId) async {
    return _paged<DnsRecord>(
      '/zones/$zoneId/dns_records',
      DnsRecord.fromJson,
      queryParameters: {'per_page': '100'},
    );
  }

  Future<DnsRecord> createDnsRecord(String zoneId, DnsRecordInput input) async {
    final result = await _request(
      'POST',
      '/zones/$zoneId/dns_records',
      body: input.toPayload(),
    );
    return DnsRecord.fromJson(_asMap(result));
  }

  Future<DnsRecord> updateDnsRecord(
    String zoneId,
    String recordId,
    DnsRecordInput input,
  ) async {
    final result = await _request(
      'PATCH',
      '/zones/$zoneId/dns_records/$recordId',
      body: input.toPayload(),
    );
    return DnsRecord.fromJson(_asMap(result));
  }

  Future<DnsRecord> setProxied(
    String zoneId,
    String recordId,
    bool proxied,
  ) async {
    final result = await _request(
      'PATCH',
      '/zones/$zoneId/dns_records/$recordId',
      body: {'proxied': proxied, if (proxied) 'ttl': 1},
    );
    return DnsRecord.fromJson(_asMap(result));
  }

  Future<void> deleteDnsRecord(String zoneId, String recordId) async {
    await _request('DELETE', '/zones/$zoneId/dns_records/$recordId');
  }

  Future<List<T>> _paged<T>(
    String path,
    T Function(Map<String, dynamic> json) parse, {
    Map<String, String>? queryParameters,
  }) async {
    final items = <T>[];
    var page = 1;
    var totalPages = 1;

    do {
      final json = await _request(
        'GET',
        path,
        queryParameters: {...?queryParameters, 'page': '$page'},
        envelope: true,
      );
      final result = json['result'];
      if (result is List) {
        for (final item in result) {
          if (item is Map<String, dynamic>) {
            items.add(parse(item));
          } else if (item is Map) {
            items.add(parse(Map<String, dynamic>.from(item)));
          }
        }
      }

      final info = json['result_info'];
      if (info is Map) {
        totalPages = _readInt(info['total_pages']) ?? page;
        final count = _readInt(info['count']) ?? 0;
        if (count == 0) break;
      } else {
        break;
      }
      page += 1;
    } while (page <= totalPages && page <= 100);

    return items;
  }

  Future<dynamic> _request(
    String method,
    String path, {
    Map<String, String>? queryParameters,
    Map<String, dynamic>? body,
    bool envelope = false,
  }) async {
    final uri = Uri.https(_host, '$_basePath$path', queryParameters);
    final request = http.Request(method, uri)
      ..headers.addAll({
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
        if (body != null) 'Content-Type': 'application/json',
      });
    if (body != null) request.body = jsonEncode(body);

    try {
      final streamed = await _client
          .send(request)
          .timeout(const Duration(seconds: 18));
      final response = await http.Response.fromStream(streamed)
          .timeout(const Duration(seconds: 18));
      final decoded = response.body.isEmpty ? null : jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw CloudflareException(
          'Cloudflare 返回了无法识别的数据',
          statusCode: response.statusCode,
        );
      }

      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          decoded['success'] != true) {
        throw CloudflareException(
          _errorMessage(decoded, response.statusCode),
          statusCode: response.statusCode,
        );
      }
      return envelope ? decoded : decoded['result'];
    } on TimeoutException {
      throw const CloudflareException('连接 Cloudflare 超时，请检查手表网络');
    } on SocketException {
      throw const CloudflareException('网络连接失败，请检查手表 Wi-Fi/蓝牙网络');
    } on http.ClientException catch (error) {
      throw CloudflareException('网络请求失败：${error.message}');
    } on FormatException {
      throw const CloudflareException('Cloudflare 返回了无效 JSON');
    }
  }

  String _errorMessage(Map<String, dynamic> json, int statusCode) {
    final errors = json['errors'];
    final messages = <String>[];
    if (errors is List) {
      for (final error in errors) {
        if (error is Map) {
          final code = error['code'];
          final message = error['message'];
          if (message != null) {
            messages.add(code == null ? '$message' : '$message ($code)');
          }
        }
      }
    }
    if (messages.isNotEmpty) return messages.join('；');
    if (statusCode == 401 || statusCode == 403) {
      return 'Token 无效或缺少 Zone/DNS 权限';
    }
    if (statusCode == 429) return '请求过于频繁，请稍后再试';
    return 'Cloudflare 请求失败（HTTP $statusCode）';
  }

  Map<String, dynamic> _asMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return <String, dynamic>{};
  }

  int? _readInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  void close() => _client.close();
}
