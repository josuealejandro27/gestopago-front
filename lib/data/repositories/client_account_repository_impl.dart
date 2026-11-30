import '../../core/network/api_endpoints.dart';
import '../../core/network/dio_client.dart';
import '../../domain/entities/client_account_entity.dart';
import '../../domain/repositories/client_account_repository.dart';

/// Implementación del repositorio de Clientes, Cuentas Bancarias y Catálogos Demográficos.
class ClientAccountRepositoryImpl implements ClientAccountRepository {
  final DioClient dioClient;

  const ClientAccountRepositoryImpl({required this.dioClient});

  @override
  Future<ClienteEntity> registerClient(ClienteRegistrationParams params) async {
    final response = await dioClient.post(
      ApiEndpoints.clientesAgregar,
      body: params.toJson(),
    );
    final data = response['data'] as Map<String, dynamic>;
    return ClienteEntity.fromJson(data);
  }

  @override
  Future<ClienteEntity?> fetchClientByEmail(String correo) async {
    final response = await dioClient.post(
      ApiEndpoints.clientesBuscar,
      body: {
        'correo': correo.trim(),
        'pagina': 0,
        'tamano': 5,
      },
    );
    final data = response['data'];
    if (data is Map<String, dynamic>) {
      final contenido = data['contenido'];
      if (contenido is List && contenido.isNotEmpty) {
        for (final item in contenido) {
          if (item is Map<String, dynamic>) {
            final client = ClienteEntity.fromJson(item);
            if (client.correo.toLowerCase() == correo.trim().toLowerCase()) {
              return client;
            }
          }
        }
        return ClienteEntity.fromJson(contenido.first as Map<String, dynamic>);
      }
    }
    return null;
  }

  @override
  Future<ClienteEntity> fetchClientById(int id) async {
    final response = await dioClient.post(
      ApiEndpoints.clientesConsultar,
      body: {'id': id},
    );
    final data = response['data'] as Map<String, dynamic>;
    return ClienteEntity.fromJson(data);
  }

  @override
  Future<List<CuentaBancariaEntity>> fetchClientAccounts({
    int? clienteId,
  }) async {
    final response = await dioClient.post(
      ApiEndpoints.cuentasBuscar,
      body: {
        if (clienteId != null) 'clienteId': clienteId,
        'pagina': 0,
        'tamano': 20,
      },
    );

    final data = response['data'];
    final accounts = <CuentaBancariaEntity>[];
    if (data is Map<String, dynamic>) {
      final contenido = data['contenido'];
      if (contenido is List) {
        for (final item in contenido) {
          if (item is Map<String, dynamic>) {
            accounts.add(CuentaBancariaEntity.fromJson(item));
          }
        }
      }
    }
    return accounts;
  }

  @override
  Future<CuentaBancariaEntity> createNumericAccount16Digits({
    required int clienteId,
    String? numeroCuenta,
  }) async {
    final body = <String, dynamic>{
      'clienteId': clienteId,
    };
    if (numeroCuenta != null && numeroCuenta.trim().isNotEmpty) {
      body['numeroCuenta'] = numeroCuenta.trim();
    }

    final response = await dioClient.post(
      ApiEndpoints.cuentasAgregar,
      body: body,
    );
    final data = response['data'] as Map<String, dynamic>;
    return CuentaBancariaEntity.fromJson(data);
  }

  @override
  Future<CuentaBancariaEntity> updateAccountStatus({
    required String numeroCuenta,
    required String estatus,
  }) async {
    final response = await dioClient.post(
      ApiEndpoints.cuentasActualizar,
      body: {
        'numeroCuenta': numeroCuenta.trim(),
        'estatus': estatus.trim().toUpperCase(),
      },
    );
    final data = response['data'] as Map<String, dynamic>;
    return CuentaBancariaEntity.fromJson(data);
  }

  @override
  Future<CuentaBancariaEntity> deleteAccount({
    required String numeroCuenta,
  }) async {
    final response = await dioClient.post(
      ApiEndpoints.cuentasEliminar,
      body: {
        'numeroCuenta': numeroCuenta.trim(),
      },
    );
    final data = response['data'] as Map<String, dynamic>;
    return CuentaBancariaEntity.fromJson(data);
  }

  @override
  Future<List<CatalogOptionEntity>> fetchGeneros() async {
    return _fetchCatalogOptions(
      ApiEndpoints.catalogoGeneroBuscar,
      fallback: const [
        CatalogOptionEntity(id: 1, nombre: 'Masculino'),
        CatalogOptionEntity(id: 2, nombre: 'Femenino'),
        CatalogOptionEntity(id: 3, nombre: 'Otro'),
        CatalogOptionEntity(id: 10, nombre: 'Prefiero no decirlo'),
      ],
    );
  }

  @override
  Future<List<CatalogOptionEntity>> fetchPaises() async {
    // En ClienteServiceImpl, nacionalidadId busca contra CatalogoPaisRepository (/catalogos/pais/buscar)
    return _fetchCatalogOptions(
      ApiEndpoints.catalogoPaisBuscar,
      fallback: const [
        CatalogOptionEntity(id: 1, nombre: 'México'),
        CatalogOptionEntity(id: 2, nombre: 'Estados Unidos'),
        CatalogOptionEntity(id: 3, nombre: 'Canadá'),
        CatalogOptionEntity(id: 4, nombre: 'España'),
        CatalogOptionEntity(id: 5, nombre: 'Colombia'),
        CatalogOptionEntity(id: 6, nombre: 'Argentina'),
        CatalogOptionEntity(id: 7, nombre: 'Chile'),
        CatalogOptionEntity(id: 8, nombre: 'Perú'),
      ],
    );
  }

  @override
  Future<List<CatalogOptionEntity>> fetchEstadosCiviles() async {
    return _fetchCatalogOptions(
      ApiEndpoints.catalogoEstadoCivilBuscar,
      fallback: const [
        CatalogOptionEntity(id: 1, nombre: 'Soltero(a)'),
        CatalogOptionEntity(id: 2, nombre: 'Casado(a)'),
        CatalogOptionEntity(id: 3, nombre: 'Divorciado(a)'),
        CatalogOptionEntity(id: 4, nombre: 'Viudo(a)'),
        CatalogOptionEntity(id: 11, nombre: 'Unión libre'),
        CatalogOptionEntity(id: 12, nombre: 'Separado(a)'),
        CatalogOptionEntity(id: 13, nombre: 'Concubinato'),
        CatalogOptionEntity(id: 14, nombre: 'Sociedad de convivencia'),
      ],
    );
  }

  Future<List<CatalogOptionEntity>> _fetchCatalogOptions(
    String endpoint, {
    required List<CatalogOptionEntity> fallback,
  }) async {
    try {
      final response = await dioClient.post(
        endpoint,
        body: {'pagina': 0, 'tamano': 50},
      );
      final data = response['data'];
      if (data is Map<String, dynamic>) {
        final contenido = data['contenido'];
        if (contenido is List && contenido.isNotEmpty) {
          final parsed = contenido
              .whereType<Map<String, dynamic>>()
              .map(CatalogOptionEntity.fromJson)
              .where((o) => o.id > 0)
              .toList();
          if (parsed.isNotEmpty) {
            return parsed;
          }
        }
      }
    } catch (_) {
      // Devuelve opciones por defecto si el servidor aún no está levantado
    }
    return fallback;
  }
}
