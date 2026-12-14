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
    final rawUser = json['user'];
    Map<String, dynamic>? parsedUser;
    if (rawUser is Map<String, dynamic>) {
      parsedUser = rawUser;
    } else if (rawUser is Map) {
      parsedUser = Map<String, dynamic>.from(rawUser);
    }

    return AuthTokens(
      accessToken: (json['accessToken'] ?? '').toString(),
      refreshToken: (json['refreshToken'] ?? '').toString(),
      tokenType: ((json['tokenType'] as String?) ?? 'Bearer').trim(),
      expiresIn: (json['expiresIn'] is int)
          ? json['expiresIn'] as int
          : int.tryParse('${json['expiresIn'] ?? ''}') ?? 3600,
      user: parsedUser,
    );
  }
}

class AuthService {
  // عدّل الـ baseUrl حسب الرابط والـ Port الحقيقي لخدمة Identity Service
  static const String defaultBaseUrl = 'http://localhost:8081';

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
              headers: {
                'Content-Type': 'application/json',
                'Accept': 'application/json',
              },
            ),
          );

  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;

  void _saveTokens(AuthTokens tokens) {
    _accessToken = tokens.accessToken;
    if (tokens.refreshToken.isNotEmpty) {
      _refreshToken = tokens.refreshToken;
    }
    if (tokens.accessToken.isNotEmpty) {
      final prefix = tokens.tokenType.isEmpty ? 'Bearer' : tokens.tokenType;
      _dio.options.headers['Authorization'] = '$prefix ${tokens.accessToken}';
    }
  }

  /// POST auth/register -> 201
  Future<AuthTokens> register({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
  }) async {
    final response = await _dio.post(
      '/auth/register',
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
      '/auth/login',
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
      '/auth/refresh',
      data: {'refreshToken': _refreshToken},
    );

    final data = response.data as Map<String, dynamic>;
    final newAccess = (data['accessToken'] ?? '').toString();
    if (newAccess.isEmpty) {
      throw Exception('Empty access token from refresh endpoint');
    }
    final tokenType = ((data['tokenType'] as String?) ?? 'Bearer').trim();

    _accessToken = newAccess;
    _dio.options.headers['Authorization'] = '$tokenType $newAccess';
    return newAccess;
  }

  /// استخراج رسالة الخطأ من GlobalExceptionHandler أو أخطاء Spring Validation أو أخطاء الشبكة
  static String parseErrorMessage(
    Object error, {
    String fallback = 'حدث خطأ غير متوقع، حاول مرة أخرى',
  }) {
    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return 'انتهت مهلة الاتصال بالسيرفر، تأكد من تشغيل الباك إند واتصالك بالشبكة.';
        case DioExceptionType.connectionError:
          return 'تعذر الاتصال بالسيرفر (${error.requestOptions.baseUrl}). تأكد من أن السيرفر يعمل وأن الرابط صحيح.';
        case DioExceptionType.cancel:
          return 'تم إلغاء الطلب.';
        default:
          break;
      }

      final statusCode = error.response?.statusCode;
      final data = error.response?.data;

      if (data is Map<String, dynamic>) {
        if (data['errors'] is List && (data['errors'] as List).isNotEmpty) {
          final errorsList = data['errors'] as List;
          final messages = errorsList
              .map((item) {
                if (item is Map && item['defaultMessage'] != null) {
                  final field = item['field'] != null
                      ? '${item['field']}: '
                      : '';
                  return '$field${item['defaultMessage']}';
                }
                return item.toString();
              })
              .where((msg) => msg.trim().isNotEmpty)
              .toList();

          if (messages.isNotEmpty) {
            return messages.join('\n');
          }
        }

        if (data['message'] != null &&
            data['message'].toString().trim().isNotEmpty &&
            data['message'].toString() != 'Validation failed') {
          return data['message'].toString();
        }

        if (data['detail'] != null &&
            data['detail'].toString().trim().isNotEmpty) {
          return data['detail'].toString();
        }
        if (data['error'] != null &&
            data['error'].toString().trim().isNotEmpty) {
          return statusCode != null
              ? '($statusCode)${data['error']}'
              : data['error'].toString();
        }
      }

      if (data is String && data.trim().isNotEmpty) {
        return data.trim();
      }

      if (statusCode == 400) {
        return 'البيانات المدخلة غير صحيحة (400 Bad Request).';
      }
      if (statusCode == 401) {
        return 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';
      }
      if (statusCode == 403) {
        return 'غير مصرح لك بتنفيذ هذه العملية (403 Forbidden).';
      }
      if (statusCode == 404) {
        return 'المسار المطلوب غير موجود على السيرفر (404 Not Found).';
      }
      if (statusCode == 409) {
        return 'هذا البريد الإلكتروني مسجل بالفعل.';
      }
      if (statusCode != null && statusCode >= 500) {
        return 'حدث خطأ داخلي في السيرفر ($statusCode).';
      }

      if (error.message != null && error.message!.trim().isNotEmpty) {
        return error.message!;
      }
    }

    return error.toString().replaceFirst('Exception: ', '').trim().isNotEmpty
        ? error.toString().replaceFirst('Exception: ', '').trim()
        : fallback;
  }
}
