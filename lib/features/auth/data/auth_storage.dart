import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// مسؤول عن حفظ/قراءة/مسح جلسة المستخدم بشكل دائم أو مؤقت للجلسة الحالية.
class AuthStorage {
  AuthStorage._();
  static final AuthStorage instance = AuthStorage._();

  static const _kAccessToken = 'stayhub_access_token';
  static const _kRefreshToken = 'stayhub_refresh_token';
  static const _kUserJson = 'stayhub_user_json';
  static const _kRememberMe = 'stayhub_remember_me';

  String? _sessionAccessToken;
  String? _sessionRefreshToken;
  Map<String, dynamic>? _sessionUser;

  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  /// حفظ الجلسة بعد تسجيل الدخول أو إنشاء الحساب.
  Future<void> saveSession({
    required String accessToken,
    String? refreshToken,
    Map<String, dynamic>? user,
    required bool rememberMe,
  }) async {
    _sessionAccessToken = accessToken;
    if (refreshToken != null && refreshToken.isNotEmpty) {
      _sessionRefreshToken = refreshToken;
    }
    if (user != null) {
      _sessionUser = Map<String, dynamic>.from(user);
    }

    await _storage.write(key: _kRememberMe, value: rememberMe ? '1' : '0');

    if (!rememberMe) {
      await _storage.delete(key: _kAccessToken);
      await _storage.delete(key: _kRefreshToken);
      await _storage.delete(key: _kUserJson);
      return;
    }

    await _storage.write(key: _kAccessToken, value: accessToken);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _storage.write(key: _kRefreshToken, value: refreshToken);
    }
    if (user != null) {
      await _storage.write(key: _kUserJson, value: jsonEncode(user));
    }
  }

  Future<bool> isRememberMeEnabled() async {
    final v = await _storage.read(key: _kRememberMe);
    return v == '1';
  }

  Future<String?> readAccessToken() async {
    if (_sessionAccessToken != null && _sessionAccessToken!.isNotEmpty) {
      return _sessionAccessToken;
    }
    final stored = await _storage.read(key: _kAccessToken);
    if (stored != null && stored.isNotEmpty) {
      _sessionAccessToken = stored;
      return stored;
    }
    return null;
  }

  Future<String?> readRefreshToken() async {
    if (_sessionRefreshToken != null && _sessionRefreshToken!.isNotEmpty) {
      return _sessionRefreshToken;
    }
    final stored = await _storage.read(key: _kRefreshToken);
    if (stored != null && stored.isNotEmpty) {
      _sessionRefreshToken = stored;
      return stored;
    }
    return null;
  }

  Future<Map<String, dynamic>?> readUser() async {
    if (_sessionUser != null) {
      return Map<String, dynamic>.from(_sessionUser!);
    }
    final raw = await _storage.read(key: _kUserJson);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        _sessionUser = decoded;
        return Map<String, dynamic>.from(decoded);
      }
      if (decoded is Map) {
        final map = Map<String, dynamic>.from(decoded);
        _sessionUser = map;
        return map;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// مسح الجلسة بالكامل (logout).
  Future<void> clear() async {
    _sessionAccessToken = null;
    _sessionRefreshToken = null;
    _sessionUser = null;
    await _storage.delete(key: _kAccessToken);
    await _storage.delete(key: _kRefreshToken);
    await _storage.delete(key: _kUserJson);
    await _storage.delete(key: _kRememberMe);
  }
}
