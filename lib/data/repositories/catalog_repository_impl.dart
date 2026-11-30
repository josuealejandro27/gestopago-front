import '../../core/config/app_config.dart';
import '../../core/error/exceptions.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/network/dio_client.dart';
import '../../domain/entities/product_entity.dart';
import '../../domain/repositories/catalog_repository.dart';

/// Implementación del repositorio de Catálogo de Productos GestoPago.
///
/// Incluye caché en memoria con TTL configurable (`AppConfig.catalogCacheTtl`)
/// y deduplicación de peticiones concurrentes para evitar solicitudes HTTP repetitivas.
class CatalogRepositoryImpl implements CatalogRepository {
  final DioClient dioClient;

  CatalogSnapshotEntity? _cachedSnapshot;
  DateTime? _lastFetchTime;
  Future<CatalogSnapshotEntity>? _inFlightRequest;

  CatalogRepositoryImpl({required this.dioClient});

  bool get _isCacheValid {
    if (_cachedSnapshot == null || _lastFetchTime == null) return false;
    return DateTime.now().difference(_lastFetchTime!) <
        AppConfig.catalogCacheTtl;
  }

  @override
  Future<CatalogSnapshotEntity> getCatalog({bool forceRefresh = false}) async {
    if (!forceRefresh && _isCacheValid) {
      return _cachedSnapshot!;
    }

    // Deduplicar llamadas simultáneas al catálogo
    if (_inFlightRequest != null) {
      return _inFlightRequest!;
    }

    _inFlightRequest = _fetchFromBackend();
    try {
      final result = await _inFlightRequest!;
      _cachedSnapshot = result;
      _lastFetchTime = DateTime.now();
      return result;
    } finally {
      _inFlightRequest = null;
    }
  }

  Future<CatalogSnapshotEntity> _fetchFromBackend() async {
    Map<String, dynamic> response;
    try {
      response = await dioClient.post(ApiEndpoints.catalogoProductos);
    } on AppException {
      // Respaldo al segundo endpoint oficial configurado en CatalogoController (/gestopago/catalogo)
      response = await dioClient.post(ApiEndpoints.gestopagoCatalogo);
    }

    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const AppException(
        code: 'CATALOGO_VACIO',
        message: 'El servidor no devolvió un catálogo de productos válido.',
      );
    }

    return CatalogSnapshotEntity.fromJson(data);
  }

  @override
  void clearCache() {
    _cachedSnapshot = null;
    _lastFetchTime = null;
  }
}
