import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// مسؤول عن حفظ/قراءة/مسح جلسة المستخدم بشكل دائم.
class AuthStorage {
  AuthStorage._();
  static final AuthStorage instance = AuthStorage._();

  static const _kAccessToken = 'stayhub_access_token';
  static const _kRefreshToken = 'stayhub_refresh_token';
  static const _kUserJson = 'stayhub_user_json';
  static const _kRememberMe = 'stayhub_remember_me';

  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  /// حفظ الجلسة بعد تسجيل الدخول.
  Future<void> saveSession({
    required String accessToken,
    String? refreshToken,
    Map<String, dynamic>? user,
    required bool rememberMe,
  }) async {
    await _storage.write(key: _kRememberMe, value: rememberMe ? '1' : '0');
    if (!rememberMe) {
      // لو المستخدم مش عايز يحفظ، منخزنش التوكن بشكل دائم.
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

  Future<String?> readAccessToken() => _storage.read(key: _kAccessToken);

  Future<String?> readRefreshToken() => _storage.read(key: _kRefreshToken);

  Future<Map<String, dynamic>?> readUser() async {
    final raw = await _storage.read(key: _kUserJson);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
      return null;
    } catch (_) {
      return null;
    }
  }

  /// مسح الجلسة بالكامل (logout).
  Future<void> clear() async {
    await _storage.delete(key: _kAccessToken);
    await _storage.delete(key: _kRefreshToken);
    await _storage.delete(key: _kUserJson);
    await _storage.delete(key: _kRememberMe);
  }
}
