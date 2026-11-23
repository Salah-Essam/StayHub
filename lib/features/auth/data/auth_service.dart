import 'package:dio/dio.dart';

class AuthTokens {
  final String accessToken;
  final String refreshToken;
  final String tokenType;
  final int expiresIn;
  final Map<String, dynamic>? user;

  AuthTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.tokenType,
    required this.expiresIn,
    this.user,
  });

  factory AuthTokens.fromJson(Map<String, dynamic> json) {
    return AuthTokens(
      accessToken: json['accessToken'] as String,
      refreshToken: json['refreshToken'] as String,
      tokenType: (json['tokenType'] as String?) ?? 'Bearer',
      expiresIn: (json['expiresIn'] as int?) ?? 3600,
      user: json['user'] is Map<String, dynamic>
          ? json['user'] as Map<String, dynamic>
          : null,
    );
  }
}

class AuthService {
  // عدّل الـ baseUrl حسب الرابط والـ Port الحقيقي لخدمة Identity Service
  static const String defaultBaseUrl = 'http://192.168.1.7:8081';

  final Dio _dio;
  String? _accessToken;
  String? _refreshToken;

  AuthService({Dio? dio, String baseUrl = defaultBaseUrl})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: baseUrl,
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 10),
              headers: {'Content-Type': 'application/json'},
            ),
          );

  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;

  void _saveTokens(AuthTokens tokens) {
    _accessToken = tokens.accessToken;
    _refreshToken = tokens.refreshToken;
    _dio.options.headers['Authorization'] =
        '${tokens.tokenType} ${tokens.accessToken}';
  }

  /// POST auth/register -> 201
  Future<AuthTokens> register({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
  }) async {
    final response = await _dio.post(
      'auth/register',
      data: {
        'email': email.trim(),
        'password': password,
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
      },
    );

    final tokens = AuthTokens.fromJson(response.data as Map<String, dynamic>);
    _saveTokens(tokens);
    return tokens;
  }

  /// POST auth/login -> 200
  Future<AuthTokens> login({
    required String email,
    required String password,
  }) async {
    final response = await _dio.post(
      'auth/login',
      data: {'email': email.trim(), 'password': password},
    );

    final tokens = AuthTokens.fromJson(response.data as Map<String, dynamic>);
    _saveTokens(tokens);
    return tokens;
  }

  /// POST auth/refresh -> 200 (لا يُرجع refreshToken جديداً، القديم يظل صالحاً)
  Future<String> refreshAccessToken() async {
    if (_refreshToken == null || _refreshToken!.isEmpty) {
      throw Exception('Missing refresh token');
    }

    final response = await _dio.post(
      'auth/refresh',
      data: {'refreshToken': _refreshToken},
    );

    final data = response.data as Map<String, dynamic>;
    final newAccess = data['accessToken'] as String;
    final tokenType = (data['tokenType'] as String?) ?? 'Bearer';

    _accessToken = newAccess;
    _dio.options.headers['Authorization'] = '$tokenType $newAccess';
    return newAccess;
  }

  /// استخراج رسالة الخطأ من GlobalExceptionHandler أو أخطاء Validation
  static String parseErrorMessage(
    Object error, {
    String fallback = 'Request failed',
  }) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map<String, dynamic> && data['message'] != null) {
        return data['message'].toString();
      }
      if (error.response?.statusCode == 401) {
        return 'Wrong email or password';
      }
      if (error.response?.statusCode == 409) {
        return 'Email already registered';
      }
      if (error.message != null && error.message!.isNotEmpty) {
        return error.message!;
      }
    }
    return fallback;
  }
}
