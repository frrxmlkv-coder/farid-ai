import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../config/app_config.dart';
import '../models/models.dart';

/// Server yoki tarmoq xatosi. [code]: network | timeout | server | http
/// [message] — serverdan kelgan matn (bo'lsa).
class ApiException implements Exception {
  final String code;
  final int? statusCode;
  final String? message;

  ApiException(this.code, {this.statusCode, this.message});

  @override
  String toString() => 'ApiException($code, $statusCode, $message)';
}

class TokenStorage {
  static const _access = 'access_token';
  static const _refresh = 'refresh_token';
  final _s = const FlutterSecureStorage(aOptions: AndroidOptions(encryptedSharedPreferences: true));

  Future<String?> get access => _s.read(key: _access);
  Future<String?> get refresh => _s.read(key: _refresh);

  Future<void> save(String access, String refresh) async {
    await _s.write(key: _access, value: access);
    await _s.write(key: _refresh, value: refresh);
  }

  Future<void> clear() async {
    await _s.delete(key: _access);
    await _s.delete(key: _refresh);
  }
}

/// Backend bilan yagona aloqa nuqtasi. Access token muddati tugasa,
/// avtomatik refresh qiladi; refresh ham o'tmasa — [onSessionExpired] chaqiriladi.
class ApiClient {
  ApiClient({TokenStorage? storage}) : tokens = storage ?? TokenStorage();

  final TokenStorage tokens;
  final http.Client _http = http.Client();
  void Function()? onSessionExpired;
  Future<bool>? _refreshing;

  Uri _uri(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('${AppConfig.apiBaseUrl}${AppConfig.apiPrefix}$path');
    return query == null ? uri : uri.replace(queryParameters: query);
  }

  Future<dynamic> _send(String method, String path,
      {Object? body, bool auth = true, Map<String, String>? query, bool retry = true}) async {
    final req = http.Request(method, _uri(path, query));
    req.headers['Accept'] = 'application/json';
    if (body != null) {
      req.headers['Content-Type'] = 'application/json; charset=utf-8';
      req.body = jsonEncode(body);
    }
    if (auth) {
      final t = await tokens.access;
      if (t != null) req.headers['Authorization'] = 'Bearer $t';
    }

    http.Response res;
    try {
      res = await http.Response.fromStream(await _http.send(req).timeout(AppConfig.requestTimeout));
    } on TimeoutException {
      throw ApiException('timeout');
    } on SocketException {
      throw ApiException('network');
    } on http.ClientException {
      throw ApiException('network');
    }

    if (res.statusCode == 401 && auth && retry) {
      if (await _tryRefresh()) {
        return _send(method, path, body: body, auth: auth, query: query, retry: false);
      }
      await tokens.clear();
      onSessionExpired?.call();
    }

    return _handle(res);
  }

  /// Fayl yuklash (multipart/form-data). So'rovni qayta yuborish uchun har safar yangidan quriladi.
  Future<dynamic> _sendMultipart(
    String path,
    Map<String, String> fields,
    Uint8List bytes,
    String filename,
    String mime, {
    bool retry = true,
  }) async {
    final req = http.MultipartRequest('POST', _uri(path));
    req.headers['Accept'] = 'application/json';
    final t = await tokens.access;
    if (t != null) req.headers['Authorization'] = 'Bearer $t';
    req.fields.addAll(fields);
    req.files.add(http.MultipartFile.fromBytes('file', bytes, filename: filename, contentType: MediaType.parse(mime)));

    http.Response res;
    try {
      res = await http.Response.fromStream(await _http.send(req).timeout(AppConfig.requestTimeout));
    } on TimeoutException {
      throw ApiException('timeout');
    } on SocketException {
      throw ApiException('network');
    } on http.ClientException {
      throw ApiException('network');
    }

    if (res.statusCode == 401 && retry) {
      if (await _tryRefresh()) {
        return _sendMultipart(path, fields, bytes, filename, mime, retry: false);
      }
      await tokens.clear();
      onSessionExpired?.call();
    }
    return _handle(res);
  }

  dynamic _handle(http.Response res) {
    final text = utf8.decode(res.bodyBytes);
    final data = text.isEmpty ? null : _safeJson(text);

    if (res.statusCode >= 200 && res.statusCode < 300) return data;
    throw ApiException(
      res.statusCode >= 500 ? 'server' : 'http',
      statusCode: res.statusCode,
      message: _detail(data),
    );
  }

  dynamic _safeJson(String text) {
    try {
      return jsonDecode(text);
    } catch (_) {
      return null;
    }
  }

  String? _detail(dynamic data) {
    if (data is Map && data['detail'] != null) {
      final d = data['detail'];
      if (d is String) return d;
      if (d is List && d.isNotEmpty && d.first is Map) return (d.first as Map)['msg']?.toString();
    }
    return null;
  }

  Future<bool> _tryRefresh() {
    return _refreshing ??= () async {
      try {
        final rt = await tokens.refresh;
        if (rt == null) return false;
        final data = await _send('POST', '/auth/refresh', body: {'refresh_token': rt}, auth: false);
        await tokens.save(data['access_token'] as String, data['refresh_token'] as String);
        return true;
      } catch (_) {
        return false;
      } finally {
        _refreshing = null;
      }
    }();
  }

  // ---------- Auth ----------
  Future<void> login(String login, String password) async {
    final d = await _send('POST', '/auth/login', body: {'login': login, 'password': password}, auth: false);
    await tokens.save(d['access_token'] as String, d['refresh_token'] as String);
  }

  Future<void> register({String? email, String? phone, required String password, String fullName = '', String language = 'uz'}) async {
    final d = await _send('POST', '/auth/register', auth: false, body: {
      if (email != null && email.isNotEmpty) 'email': email,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
      'password': password,
      'full_name': fullName,
      'language': language,
    });
    await tokens.save(d['access_token'] as String, d['refresh_token'] as String);
  }

  Future<bool> hasSession() async => (await tokens.refresh) != null;
  Future<void> logout() => tokens.clear();

  // ---------- User ----------
  Future<User> me() async => User.fromJson(await _send('GET', '/users/me') as Map<String, dynamic>);

  Future<User> updateMe({String? fullName, String? language}) async => User.fromJson(
        await _send('PATCH', '/users/me', body: {
          if (fullName != null) 'full_name': fullName,
          if (language != null) 'language': language,
        }) as Map<String, dynamic>,
      );

  Future<void> changePassword(String oldPassword, String newPassword) =>
      _send('POST', '/users/me/password', body: {'old_password': oldPassword, 'new_password': newPassword});

  Future<Usage> usage() async => Usage.fromJson(await _send('GET', '/users/me/usage') as Map<String, dynamic>);

  // ---------- Chat ----------
  Future<ChatReply> sendMessage(String message,
      {int? conversationId, String feature = 'chat', Map<String, String> options = const {}}) async {
    final d = await _send('POST', '/chat', body: {
      'message': message,
      'conversation_id': conversationId,
      'feature': feature,
      'options': options,
    });
    return ChatReply.fromJson(d as Map<String, dynamic>);
  }

  Future<ChatReply> sendFile({
    required String feature,
    required Uint8List bytes,
    required String filename,
    required String mime,
    String message = '',
    int? conversationId,
  }) async {
    final d = await _sendMultipart(
      '/chat/file',
      {
        'feature': feature,
        'message': message,
        if (conversationId != null) 'conversation_id': '$conversationId',
      },
      bytes,
      filename,
      mime,
    );
    return ChatReply.fromJson(d as Map<String, dynamic>);
  }

  Future<List<Conversation>> conversations() async {
    final d = await _send('GET', '/conversations') as List;
    return d.map((e) => Conversation.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<ChatMessage>> conversationMessages(int id) async {
    final d = await _send('GET', '/conversations/$id') as Map<String, dynamic>;
    return (d['messages'] as List).map((e) => ChatMessage.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> deleteConversation(int id) => _send('DELETE', '/conversations/$id');
  Future<void> deleteAllConversations() => _send('DELETE', '/conversations');

  // ---------- Plans ----------
  Future<List<Plan>> plans() async {
    final d = await _send('GET', '/plans', auth: false) as List;
    return d.map((e) => Plan.fromJson(e as Map<String, dynamic>)).toList();
  }
}
