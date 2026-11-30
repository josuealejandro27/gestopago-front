import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

/// Servicio de almacenamiento seguro para tokens JWT, estado de verificación 2FA,
/// metadatos de sesión e identificadores de idempotencia en custodia.
///
/// Cumple con las directrices de seguridad para Flutter y Web:
/// - Utiliza `flutter_secure_storage` (Keystore en Android, Keychain en iOS, WebCrypto en Web).
/// - JAMÁS almacena contraseñas ni PINs en texto plano.
class SecureStorageService {
  static const String _keyJwtToken = 'gp_auth_jwt_token';
  static const String _keyUserSessionJson = 'gp_user_session_meta';
  static const String _key2faVerified = 'gp_session_2fa_verified';
  static const String _keyDeviceId = 'gp_client_device_id';
  static const String _keyServerBaseUrl = 'gp_server_base_url';
  static const String _keyPendingTxJson = 'gp_pending_custody_tx';

  final FlutterSecureStorage? _secureStorage;
  final Map<String, String> _memoryFallback = {};
  final bool _useMemoryOnly;

  SecureStorageService({
    FlutterSecureStorage? secureStorage,
    bool useMemoryOnly = false,
  })  : _useMemoryOnly = useMemoryOnly,
        _secureStorage = useMemoryOnly
            ? null
            : (secureStorage ??
                const FlutterSecureStorage(
                  aOptions: AndroidOptions(encryptedSharedPreferences: true),
                ));

  Future<void> _write(String key, String value) async {
    _memoryFallback[key] = value;
    final storage = _secureStorage;
    if (_useMemoryOnly || storage == null) return;
    try {
      await storage.write(key: key, value: value);
    } catch (_) {
      // Fallback seguro en memoria cuando se ejecuta en entorno de test o sin keyring
    }
  }

  Future<String?> _read(String key) async {
    final storage = _secureStorage;
    if (_useMemoryOnly || storage == null) {
      return _memoryFallback[key];
    }
    try {
      final val = await storage.read(key: key);
      if (val != null) {
        _memoryFallback[key] = val;
        return val;
      }
    } catch (_) {
      // Usa respaldo en memoria
    }
    return _memoryFallback[key];
  }

  Future<void> _delete(String key) async {
    _memoryFallback.remove(key);
    final storage = _secureStorage;
    if (_useMemoryOnly || storage == null) return;
    try {
      await storage.delete(key: key);
    } catch (_) {}
  }

  // --- Gestión Segura de Token JWT ---

  Future<void> saveJwtToken(String token) async {
    await _write(_keyJwtToken, token.trim());
  }

  Future<String?> getJwtToken() async {
    return _read(_keyJwtToken);
  }

  // --- Estado de Verificación 2FA de la Sesión ---

  Future<void> set2faVerified(bool verified) async {
    await _write(_key2faVerified, verified ? 'true' : 'false');
  }

  Future<bool> is2faVerified() async {
    final val = await _read(_key2faVerified);
    return val == 'true';
  }

  // --- Metadatos del Usuario Autenticado (sin contraseña ni PIN) ---

  Future<void> saveUserSessionMeta(Map<String, dynamic> meta) async {
    final safeMeta = Map<String, dynamic>.from(meta)
      ..remove('password')
      ..remove('pin')
      ..remove('codigo');
    await _write(_keyUserSessionJson, jsonEncode(safeMeta));
  }

  Future<Map<String, dynamic>?> getUserSessionMeta() async {
    final raw = await _read(_keyUserSessionJson);
    if (raw == null || raw.isEmpty) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  // --- Identificador Único de Dispositivo Cliente ---

  Future<String> getOrCreateDeviceId() async {
    var existing = await _read(_keyDeviceId);
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }
    final generated = 'dev-${const Uuid().v4()}';
    await _write(_keyDeviceId, generated);
    return generated;
  }

  // --- Custodia Local de Transacción en Timeout para evitar Doble Cobro ---

  Future<void> savePendingTransaction(Map<String, dynamic> txMeta) async {
    final safeMeta = Map<String, dynamic>.from(txMeta)..remove('pin');
    await _write(_keyPendingTxJson, jsonEncode(safeMeta));
  }

  Future<Map<String, dynamic>?> getPendingTransaction() async {
    final raw = await _read(_keyPendingTxJson);
    if (raw == null || raw.isEmpty) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<void> clearPendingTransaction() async {
    await _delete(_keyPendingTxJson);
  }

  // --- Persistencia de URL del Backend ---

  Future<void> saveServerBaseUrl(String url) async {
    await _write(_keyServerBaseUrl, url.trim());
  }

  Future<String?> getSavedServerBaseUrl() async {
    return _read(_keyServerBaseUrl);
  }

  /// Limpia toda la información de sesión al cerrar sesión o detectar sesión inválida.
  Future<void> clearAuthSession() async {
    await _delete(_keyJwtToken);
    await _delete(_keyUserSessionJson);
    await _delete(_key2faVerified);
  }
}
