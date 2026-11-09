
import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SecureAuthStorage extends LocalStorage {
  SecureAuthStorage._();

  static final SecureAuthStorage instance = SecureAuthStorage._();

  factory SecureAuthStorage() => instance;

  static const String _rememberMeKey = 'supabase_remember_me';

  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  bool _rememberMe = true;
  Timer? _expiryTimer;

  bool get rememberMe => _rememberMe;

  Future<void> setRememberMe(bool value) async {
    _rememberMe = value;
    await _storage.write(key: _rememberMeKey, value: value.toString());
  }

  @override
  Future<void> initialize() async {
    final storedRemember = await _storage.read(key: _rememberMeKey);
    if (storedRemember != null) {
      _rememberMe = storedRemember == 'true';
    }
  }

  @override
  Future<String?> accessToken() async {
    final raw = await _storage.read(key: supabasePersistSessionKey);
    if (raw == null) return null;

    if (!_rememberMe && _isSessionExpired(raw)) {
      await removePersistedSession();
      return null;
    }

    _scheduleExpiryIfNeeded(raw);
    return raw;
  }

  @override
  Future<bool> hasAccessToken() async {
    final token = await accessToken();
    return token != null;
  }

  @override
  Future<void> persistSession(String persistSessionString) async {
    var payload = persistSessionString;

    if (!_rememberMe) {
      try {
        final decoded = jsonDecode(persistSessionString);
        if (decoded is Map<String, dynamic>) {
          decoded['refresh_token'] = null;
          payload = jsonEncode(decoded);
        }
      } catch (_) {
        // Keep original payload if JSON structure is unexpected.
      }
    }

    await _storage.write(
      key: supabasePersistSessionKey,
      value: payload,
    );
    _scheduleExpiryIfNeeded(payload);
  }

  @override
  Future<void> removePersistedSession() async {
    _expiryTimer?.cancel();
    _expiryTimer = null;
    await _storage.delete(key: supabasePersistSessionKey);
    await _storage.delete(key: _rememberMeKey);
  }

  bool _isSessionExpired(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) return true;
      final expiresAt = decoded['expires_at'];
      if (expiresAt is! int) return true;
      final expiry = DateTime.fromMillisecondsSinceEpoch(expiresAt * 1000);
      return DateTime.now().isAfter(expiry);
    } catch (_) {
      return true;
    }
  }

  void _scheduleExpiryIfNeeded(String rawJson) {
    _expiryTimer?.cancel();
    _expiryTimer = null;

    if (_rememberMe) return;

    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) return;
      final expiresAt = decoded['expires_at'];
      if (expiresAt is! int) return;

      final expiry = DateTime.fromMillisecondsSinceEpoch(expiresAt * 1000);
      final remaining = expiry.difference(DateTime.now());
      if (remaining <= Duration.zero) {
        unawaited(
          Supabase.instance.client.auth.signOut(scope: SignOutScope.local),
        );
        return;
      }

      _expiryTimer = Timer(remaining, () {
        unawaited(
          Supabase.instance.client.auth.signOut(scope: SignOutScope.local),
        );
      });
    } catch (_) {}
  }
}

