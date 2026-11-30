import '../entities/product_entity.dart';

/// Contrato de repositorio en la capa Domain para el Catálogo de Productos GestoPago.
abstract class CatalogRepository {
  Future<CatalogSnapshotEntity> getCatalog({bool forceRefresh = false});

  void clearCache();
}
