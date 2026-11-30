import '../entities/client_account_entity.dart';

/// Contrato de repositorio en la capa Domain para Clientes, Cuentas Bancarias y Catálogos Demográficos.
abstract class ClientAccountRepository {
  Future<ClienteEntity> registerClient(ClienteRegistrationParams params);

  Future<ClienteEntity?> fetchClientByEmail(String correo);

  Future<ClienteEntity> fetchClientById(int id);

  Future<List<CuentaBancariaEntity>> fetchClientAccounts({int? clienteId});

  Future<CuentaBancariaEntity> createNumericAccount16Digits({
    required int clienteId,
    String? numeroCuenta,
  });

  Future<CuentaBancariaEntity> updateAccountStatus({
    required String numeroCuenta,
    required String estatus,
  });

  Future<CuentaBancariaEntity> deleteAccount({
    required String numeroCuenta,
  });

  Future<List<CatalogOptionEntity>> fetchGeneros();

  Future<List<CatalogOptionEntity>> fetchPaises();

  Future<List<CatalogOptionEntity>> fetchEstadosCiviles();
}
