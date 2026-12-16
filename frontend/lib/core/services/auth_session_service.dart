import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class OtpChallengeResult {
  const OtpChallengeResult({
    required this.email,
    required this.message,
    required this.expiresInSeconds,
    this.devOtp,
  });

  final String email;
  final String message;
  final int expiresInSeconds;
  final String? devOtp;

  factory OtpChallengeResult.fromJson(Map<String, dynamic> map) {
    return OtpChallengeResult(
      email: (map['email'] as String?) ?? '',
      message: (map['message'] as String?) ?? 'Verification code sent.',
      expiresInSeconds: (map['expires_in_seconds'] as num?)?.toInt() ?? 600,
      devOtp: kDebugMode ? map['dev_otp'] as String? : null,
    );
  }
}

class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.expiresAt,
    required this.userId,
    required this.email,
    required this.fullName,
    this.refreshToken,
    this.profileCompleted = true,
  });

  final String accessToken;
  final String? refreshToken;
  final int expiresAt;
  final String userId;
  final String email;
  final String fullName;
  final bool profileCompleted;

  bool get isExpired =>
      DateTime.now().millisecondsSinceEpoch >= (expiresAt * 1000) - 5000;

  bool get rememberMe => refreshToken != null && refreshToken!.isNotEmpty;

  AuthSession copyWith({bool? profileCompleted}) {
    return AuthSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresAt: expiresAt,
      userId: userId,
      email: email,
      fullName: fullName,
      profileCompleted: profileCompleted ?? this.profileCompleted,
    );
  }

  factory AuthSession.fromAuthResponse(Map<String, dynamic> map) {
    final user = map['user'] as Map<String, dynamic>;
    return AuthSession(
      accessToken: map['access_token'] as String,
      refreshToken: map['refresh_token'] as String?,
      expiresAt: (map['expires_at'] as num).toInt(),
      userId: user['id'] as String,
      email: user['email'] as String,
      fullName: (user['full_name'] as String?) ?? '',
      profileCompleted: (user['profile_completed'] as bool?) ?? true,
    );
  }

  factory AuthSession.fromStorageJson(Map<String, dynamic> map) {
    return AuthSession(
      accessToken: map['access_token'] as String,
      refreshToken: map['refresh_token'] as String?,
      expiresAt: (map['expires_at'] as num).toInt(),
      userId: map['user_id'] as String,
      email: map['email'] as String,
      fullName: (map['full_name'] as String?) ?? '',
      profileCompleted: (map['profile_completed'] as bool?) ?? true,
    );
  }

  Map<String, dynamic> toStorageJson() => {
    'access_token': accessToken,
    'refresh_token': refreshToken,
    'expires_at': expiresAt,
    'user_id': userId,
    'email': email,
    'full_name': fullName,
    'profile_completed': profileCompleted,
  };
}

class AuthSessionService {
  AuthSessionService._();

  static final AuthSessionService instance = AuthSessionService._();

  static const String _sessionStorageKey = 'tic_auth_session_v1';

  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  final http.Client _http = http.Client();

  bool _initialized = false;
  AuthSession? _session;
  Timer? _expiryTimer;

  final ValueNotifier<int> authStateListenable = ValueNotifier<int>(0);
  Future<void> Function()? onSessionCleared;

  bool get isInitialized => _initialized;
  AuthSession? get currentSession => _session;
  String? get currentUserId => _session?.userId;

  bool get hasActiveSession {
    if (!_initialized) return false;
    final s = _session;
    if (s == null) return false;
    if (s.isExpired && !s.rememberMe) return false;
    return true;
  }

  Future<void> initialize() async {
    // Validate base URL early so misconfiguration fails fast.
    ApiConfig.baseUrl;

    try {
      final raw = await _storage.read(key: _sessionStorageKey);
      if (raw != null) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          final restored = AuthSession.fromStorageJson(decoded);
          if (!restored.isExpired) {
            _session = restored;
            _scheduleExpiryTimer();
          } else if (restored.rememberMe) {
            _session = restored;
            final refreshed = await refreshSession();
            if (!refreshed) {
              await _clearLocalSession(notify: false);
            }
          } else {
            await _clearLocalSession(notify: false);
          }
        } else {
          await _clearLocalSession(notify: false);
        }
      }
    } catch (_) {
      await _clearLocalSession(notify: false);
    }

    _initialized = true;
    authStateListenable.value++;
  }

  Future<OtpChallengeResult> register({
    required String email,
    required String password,
    required String fullName,
    String? turnstileToken,
  }) async {
    final data = await _postJson(
      ApiConfig.authUri('/register'),
      {
        'email': email.trim(),
        'password': password,
        'full_name': fullName.trim(),
        if (turnstileToken != null && turnstileToken.trim().isNotEmpty)
          'turnstile_token': turnstileToken.trim(),
      },
    );
    return OtpChallengeResult.fromJson(data);
  }

  Future<AuthSession> verifyOtp({
    required String email,
    required String code,
  }) async {
    final data = await _postJson(
      ApiConfig.authUri('/verify-otp'),
      {'email': email.trim(), 'code': code.trim()},
    );
    final session = AuthSession.fromAuthResponse(data);
    await _setSession(session);
    return session;
  }

  Future<OtpChallengeResult> resendOtp({required String email}) async {
    final data = await _postJson(
      ApiConfig.authUri('/resend-otp'),
      {'email': email.trim()},
    );
    return OtpChallengeResult.fromJson(data);
  }

  Future<void> markProfileCompleted() async {
    final current = _session;
    if (current == null || current.profileCompleted) return;
    await _setSession(current.copyWith(profileCompleted: true));
  }

  Future<AuthSession> login({
    required String email,
    required String password,
    required bool rememberMe,
    String? turnstileToken,
  }) async {
    final data = await _postJson(
      ApiConfig.authUri('/login'),
      {
        'email': email.trim(),
        'password': password,
        'remember_me': rememberMe,
        if (turnstileToken != null && turnstileToken.trim().isNotEmpty)
          'turnstile_token': turnstileToken.trim(),
      },
    );
    final session = AuthSession.fromAuthResponse(data);
    await _setSession(session);
    return session;
  }

  Future<bool> refreshSession() async {
    final currentRefresh = _session?.refreshToken;
    if (currentRefresh == null || currentRefresh.isEmpty) {
      return false;
    }

    try {
      final data = await _postJson(
        ApiConfig.authUri('/refresh'),
        {'refresh_token': currentRefresh},
      );
      final next = AuthSession.fromAuthResponse(data);
      await _setSession(next);
      return true;
    } catch (_) {
      await _clearLocalSession();
      return false;
    }
  }

  Future<void> logout() async {
    final s = _session;
    try {
      if (s != null) {
        await _http
            .post(
              ApiConfig.authUri('/logout'),
              headers: {
                'Content-Type': 'application/json',
                'Authorization': 'Bearer ${s.accessToken}',
              },
              body: jsonEncode({'refresh_token': s.refreshToken}),
            )
            .timeout(const Duration(seconds: 10));
      }
    } catch (_) {
      // Always clear local session even if server is unreachable during logout.
    } finally {
      await _clearLocalSession();
    }
  }

  Future<String> forgotPassword({
    required String email,
    String? turnstileToken,
  }) async {
    final data = await _postJson(
      ApiConfig.authUri('/forgot-password'),
      {
        'email': email.trim(),
        if (turnstileToken != null && turnstileToken.trim().isNotEmpty)
          'turnstile_token': turnstileToken.trim(),
      },
    );
    return (data['message'] as String?) ??
        'If the email is registered, a password reset instruction has been sent.';
  }

  Future<String> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    final data = await _postJson(
      ApiConfig.authUri('/reset-password'),
      {'token': token.trim(), 'new_password': newPassword},
    );
    return (data['message'] as String?) ??
        'Password has been reset successfully.';
  }

  Future<http.Response> authorizedRequest({
    required String method,
    required Uri uri,
    Map<String, String>? headers,
    Object? body,
  }) async {
    var session = _session;
    if (session == null) {
      throw const ApiException('User must be signed in.', statusCode: 401);
    }

    if (session.isExpired) {
      if (session.rememberMe && await refreshSession()) {
        session = _session!;
      } else {
        await _clearLocalSession();
        throw const ApiException('Session expired. Please sign in again.', statusCode: 401);
      }
    }

    Future<http.Response> send(String token) {
      final mergedHeaders = <String, String>{
        'Authorization': 'Bearer $token',
        if (body != null) 'Content-Type': 'application/json',
        ...?headers,
      };
      final request = http.Request(method, uri)..headers.addAll(mergedHeaders);
      if (body != null) {
        request.body = body is String ? body : jsonEncode(body);
      }
      return _http.send(request).then(http.Response.fromStream).timeout(
        const Duration(seconds: 15),
      );
    }

    var response = await send(session.accessToken);
    if (response.statusCode == 401 && session.rememberMe) {
      if (await refreshSession() && _session != null) {
        response = await send(_session!.accessToken);
      }
    }
    return response;
  }

  Future<void> _setSession(AuthSession session) async {
    _session = session;
    await _storage.write(
      key: _sessionStorageKey,
      value: jsonEncode(session.toStorageJson()),
    );
    _scheduleExpiryTimer();
    authStateListenable.value++;
  }

  Future<void> _clearLocalSession({bool notify = true}) async {
    _expiryTimer?.cancel();
    _expiryTimer = null;
    _session = null;
    try {
      await _storage.delete(key: _sessionStorageKey);
    } catch (_) {}
    if (onSessionCleared != null) {
      try {
        await onSessionCleared!();
      } catch (_) {}
    }
    if (notify) {
      authStateListenable.value++;
    }
  }

  void _scheduleExpiryTimer() {
    _expiryTimer?.cancel();
    _expiryTimer = null;

    final s = _session;
    if (s == null || s.rememberMe) return;

    final expiry = DateTime.fromMillisecondsSinceEpoch(s.expiresAt * 1000);
    final remaining = expiry.difference(DateTime.now());
    if (remaining <= Duration.zero) {
      unawaited(_clearLocalSession());
      return;
    }

    _expiryTimer = Timer(remaining, () {
      unawaited(_clearLocalSession());
    });
  }

  Future<Map<String, dynamic>> _postJson(
    Uri uri,
    Map<String, dynamic> payload,
  ) async {
    try {
      final response = await _http
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 15));

      final decoded = response.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(response.body);
      final map = decoded is Map<String, dynamic>
          ? decoded
          : <String, dynamic>{};

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return map;
      }

      final errorMsg = (map['error'] as String?) ?? 'Request failed. Please try again.';
      throw ApiException(errorMsg, statusCode: response.statusCode);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw const ApiException(
        'Unable to connect to server. Please check your internet connection.',
      );
    } on TimeoutException {
      throw const ApiException('Server request timed out. Please try again.');
    } catch (_) {
      throw const ApiException('Unexpected error occurred. Please try again.');
    }
  }
}
