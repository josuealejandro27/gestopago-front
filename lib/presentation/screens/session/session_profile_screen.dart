import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/validators/input_formatters.dart';
import '../../../core/validators/input_validators.dart';
import '../../../domain/entities/client_account_entity.dart';
import '../../../domain/entities/product_entity.dart';
import '../../providers/auth_session_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/purchase_provider.dart';
import '../../widgets/recibo_transaccion_widget.dart';

/// Pantalla responsiva de Administración de Sesión Única, Cuentas Bancarias
/// y Verificador de Transacciones en Custodia (Módulos 1 y 4).
///
/// Permite demostrar durante la evaluación práctica:
/// - Qué sesión está activa en el servidor PostgreSQL (`POST /sesiones/activa`).
/// - Qué sucede cuando se inicia sesión en otro dispositivo (detección real de `401 SESION_INVALIDA`).
/// - Cierre remoto de sesión por UUID (`POST /sesiones/cerrar-remota`).
/// - Administración de cuentas bancarias de 16 dígitos numéricos (`POST /cuentas/buscar` y `/cuentas/agregar`).
/// - Consulta de estado real de cualquier transacción por Folio o Clave de Idempotencia (`POST /transacciones/consultar`).
class SessionProfileScreen extends StatefulWidget {
  const SessionProfileScreen({super.key});

  @override
  State<SessionProfileScreen> createState() => _SessionProfileScreenState();
}

class _SessionProfileScreenState extends State<SessionProfileScreen> {
  final _remoteSessionIdCtrl = TextEditingController();
  final _customAccountCtrl = TextEditingController();
  final _txLookupCtrl = TextEditingController();
  final _currencyFormat = NumberFormat.currency(locale: 'es_MX', symbol: '\$');
  final _dateFormat = DateFormat('yyyy-MM-dd HH:mm:ss');

  @override
  void dispose() {
    _remoteSessionIdCtrl.dispose();
    _customAccountCtrl.dispose();
    _txLookupCtrl.dispose();
    super.dispose();
  }

  Future<void> _openCreateAccountDialog() async {
    _customAccountCtrl.clear();
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Abrir Cuenta Bancaria de 16 Dígitos',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Puedes dejar el campo vacío para que el servidor genere automáticamente los 16 dígitos numéricos o ingresar un número específico de 16 dígitos.',
                style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _customAccountCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: AppInputFormatters.digitsOnly(maxLength: 16),
                decoration: const InputDecoration(
                  labelText: 'Número de Cuenta (Opcional - 16 dígitos)',
                  hintText: 'Ej. 4444000000000101',
                  prefixIcon: Icon(Icons.credit_card_rounded),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return null;
                  return InputValidators.validateBankAccount16Digits(val);
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              Navigator.of(ctx).pop();
              final auth = context.read<AuthSessionProvider>();
              final ok = await auth.createNew16DigitAccount(
                custom16Digits: _customAccountCtrl.text.trim().isEmpty
                    ? null
                    : _customAccountCtrl.text.trim(),
              );
              if (ok && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Nueva cuenta de 16 dígitos creada con éxito.'),
                    backgroundColor: AppTheme.emeraldSuccess,
                  ),
                );
              }
            },
            child: const Text('Crear Cuenta'),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleAccountStatus(CuentaBancariaEntity cuenta) async {
    final auth = context.read<AuthSessionProvider>();
    final newStatus = cuenta.isActiva ? 'BLOQUEADA' : 'ACTIVA';
    final actionLabel = cuenta.isActiva ? 'desactivar y bloquear' : 'reactivar';

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${cuenta.isActiva ? "Desactivar" : "Reactivar"} Cuenta'),
        content: Text(
          '¿Deseas $actionLabel la cuenta bancaria ${cuenta.numeroCuenta}?\n\n'
          '${cuenta.isActiva ? "Mientras esté bloqueada, no podrá usarse para realizar compras ni pagos." : "Al reactivarla, podrás volver a usar su saldo para compras."}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: cuenta.isActiva
                  ? AppTheme.amberWarning
                  : AppTheme.emeraldSuccess,
            ),
            child: Text(cuenta.isActiva ? 'Bloquear' : 'Reactivar'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      final ok = await auth.updateAccountStatus(
        numeroCuenta: cuenta.numeroCuenta,
        estatus: newStatus,
      );
      if (ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('Cuenta ${cuenta.numeroCuenta} actualizada a $newStatus.'),
            backgroundColor: AppTheme.royalBlue,
          ),
        );
      }
    }
  }

  Future<void> _confirmDeleteAccount(CuentaBancariaEntity cuenta) async {
    final auth = context.read<AuthSessionProvider>();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar / Cancelar Cuenta'),
        content: Text(
          '¿Estás seguro de que deseas eliminar y cancelar la cuenta bancaria ${cuenta.numeroCuenta}?\n\n'
          'Esta acción cancelará definitivamente la cuenta.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.crimsonError,
            ),
            child: const Text('Eliminar Cuenta'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      final ok = await auth.deleteAccount(cuenta.numeroCuenta);
      if (ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('Cuenta ${cuenta.numeroCuenta} eliminada y cancelada.'),
            backgroundColor: AppTheme.crimsonError,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthSessionProvider>();
    final purchase = context.watch<PurchaseProvider>();
    final session = auth.activeSession;
    final profile = auth.clienteProfile;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // SECCIÓN 1: CONTROL DE SESIÓN ÚNICA ACTIVA EN SERVIDOR
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFECFDF5),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.phonelink_lock_rounded,
                              color: AppTheme.emeraldSuccess,
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Monitor de Sesión Única Activa (Respaldado en Servidor)',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  'Verifica en tiempo real que ningún otro dispositivo haya reemplazado tu sesión.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 28),
                      if (session != null) ...[
                        _buildInfoRow(
                          'ID de Sesión (UUID en PostgreSQL)',
                          session.sessionId,
                        ),
                        _buildInfoRow('Correo Autenticado', session.correo),
                        _buildInfoRow(
                          'Plataforma Registrada',
                          session.plataforma,
                        ),
                        _buildInfoRow(
                          'Estado en Servidor',
                          '${session.estado} (2FA Verificado)',
                        ),
                        if (session.ipOrigen != null)
                          _buildInfoRow('Dirección IP Origen', session.ipOrigen!),
                        if (session.fechaCreacion != null)
                          _buildInfoRow(
                            'Inicio de Sesión',
                            _dateFormat.format(session.fechaCreacion!),
                          ),
                        if (session.ultimaActividad != null)
                          _buildInfoRow(
                            'Última Actividad',
                            _dateFormat.format(session.ultimaActividad!),
                          ),
                        if (session.fechaExpiracion != null)
                          _buildInfoRow(
                            'Expiración Máxima',
                            _dateFormat.format(session.fechaExpiracion!),
                          ),
                      ] else
                        const Text(
                          'Pulsa "Verificar Estado de Sesión en Servidor" para sincronizar los metadatos de tu sesión activa.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          ElevatedButton.icon(
                            key: const Key('check_server_session_button'),
                            onPressed: auth.isLoading
                                ? null
                                : () async {
                                    final messenger =
                                        ScaffoldMessenger.of(context);
                                    final valid = await auth
                                        .verifySessionStillActiveOnServer();
                                    if (valid && mounted) {
                                      messenger.showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Sesión verificada en el servidor: ACTIVA y exclusiva en este dispositivo.',
                                          ),
                                          backgroundColor:
                                              AppTheme.emeraldSuccess,
                                        ),
                                      );
                                    }
                                  },
                            icon: const Icon(Icons.verified_rounded, size: 18),
                            label: const Text(
                              'Verificar Sesión Activa',
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed:
                                auth.isLoading ? null : () => auth.logout(),
                            icon: const Icon(Icons.logout_rounded, size: 18),
                            label: const Text(
                              'Cerrar Sesión',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Cerrar Sesión Remota por ID:',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _remoteSessionIdCtrl,
                              inputFormatters:
                                  AppInputFormatters.noSpaces(maxLength: 60),
                              decoration: const InputDecoration(
                                hintText:
                                    'UUID de sesión remota (o vacío para cerrar la activa)',
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton(
                            onPressed: auth.isLoading
                                ? null
                                : () => auth.terminateRemoteSessionById(
                                      sessionId:
                                          _remoteSessionIdCtrl.text.trim(),
                                    ),
                            child: const Text('Finalizar Remota'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // SECCIÓN 2: CUENTAS BANCARIAS Y PERFIL DEL CLIENTE
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Cuentas Bancarias y Perfil del Titular',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  'Selecciona la cuenta activa de 16 dígitos para tus compras en GestoPago.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: _openCreateAccountDialog,
                            icon: const Icon(Icons.add_card_rounded, size: 18),
                            label: const Text('Nueva Cuenta 16 Díg.'),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      if (profile != null) ...[
                        _buildInfoRow('Titular', profile.nombreCompleto),
                        _buildInfoRow('CURP / RFC', '${profile.curp}  |  ${profile.rfc}'),
                        _buildInfoRow('Correo Electrónico', profile.correo),
                        if (profile.numeroTelefono != null)
                          _buildInfoRow(
                            'Teléfono',
                            profile.numeroTelefono.toString(),
                          ),
                        const SizedBox(height: 12),
                      ],
                      if (auth.cuentas.isEmpty)
                        const Text(
                          'No se encontraron cuentas asociadas. Puedes abrir una cuenta de 16 dígitos con el botón superior.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                          ),
                        )
                      else
                        ...auth.cuentas.map((cuenta) {
                          final isSelected = auth.selectedCuenta?.numeroCuenta ==
                              cuenta.numeroCuenta;
                          final isActiva = cuenta.isActiva;
                          final isBloqueada = cuenta.isBloqueada;
                          final isCancelada = cuenta.isCancelada;

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Material(
                              color: isSelected
                                  ? const Color(0xFFEFF6FF)
                                  : isCancelada
                                      ? const Color(0xFFF8FAFC)
                                      : const Color(0xFFF8FAFC),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(
                                  color: isSelected
                                      ? AppTheme.accentBlue
                                      : AppTheme.cardBorder,
                                  width: isSelected ? 1.8 : 1,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: () {
                                  if (isCancelada) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Esta cuenta ha sido cancelada y no puede ser utilizada.',
                                        ),
                                        backgroundColor: AppTheme.crimsonError,
                                      ),
                                    );
                                    return;
                                  }
                                  if (isBloqueada) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Esta cuenta está bloqueada / desactivada. Reactívala para usarla.',
                                        ),
                                        backgroundColor: AppTheme.amberWarning,
                                      ),
                                    );
                                    return;
                                  }
                                  auth.selectCuenta(cuenta);
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.credit_card_rounded,
                                            color: isSelected
                                                ? AppTheme.royalBlue
                                                : isCancelada
                                                    ? const Color(0xFF94A3B8)
                                                    : isBloqueada
                                                        ? AppTheme.amberWarning
                                                        : AppTheme.textSecondary,
                                            size: 22,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              'Cuenta: ${cuenta.numeroCuenta}',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 14.5,
                                                decoration: isCancelada
                                                    ? TextDecoration.lineThrough
                                                    : null,
                                                color: isCancelada
                                                    ? const Color(0xFF94A3B8)
                                                    : null,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          _buildStatusBadge(cuenta.estatus),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            cuenta.is16NumericDigits
                                                ? '16 dígitos numéricos'
                                                : 'Formato alfanumérico',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppTheme.textSecondary,
                                            ),
                                          ),
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                '${_currencyFormat.format(cuenta.saldo)} MXN',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 15.5,
                                                  color: isCancelada
                                                      ? const Color(0xFF94A3B8)
                                                      : isBloqueada
                                                          ? AppTheme.amberWarning
                                                          : AppTheme.royalBlue,
                                                ),
                                              ),
                                              if (!isCancelada) ...[
                                                const SizedBox(width: 4),
                                                PopupMenuButton<String>(
                                                  tooltip: 'Opciones de cuenta',
                                                  icon: const Icon(
                                                    Icons.more_vert_rounded,
                                                    size: 20,
                                                  ),
                                                  onSelected: (action) {
                                                    if (action == 'toggle') {
                                                      _toggleAccountStatus(cuenta);
                                                    } else if (action == 'delete') {
                                                      _confirmDeleteAccount(cuenta);
                                                    }
                                                  },
                                                  itemBuilder: (ctx) => [
                                          PopupMenuItem(
                                            value: 'toggle',
                                            child: Row(
                                              children: [
                                                Icon(
                                                  isActiva
                                                      ? Icons.block_rounded
                                                      : Icons.check_circle_outline_rounded,
                                                  size: 18,
                                                  color: isActiva
                                                      ? AppTheme.amberWarning
                                                      : AppTheme.emeraldSuccess,
                                                ),
                                                const SizedBox(width: 8),
                                                Text(
                                                  isActiva
                                                      ? 'Desactivar / Bloquear'
                                                      : 'Reactivar Cuenta',
                                                ),
                                              ],
                                            ),
                                          ),
                                          const PopupMenuItem(
                                            value: 'delete',
                                            child: Row(
                                              children: [
                                                Icon(
                                                  Icons.delete_outline_rounded,
                                                  size: 18,
                                                  color: AppTheme.crimsonError,
                                                ),
                                                SizedBox(width: 8),
                                                Text(
                                                  'Eliminar / Cancelar',
                                                  style: TextStyle(
                                                    color: AppTheme.crimsonError,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // SECCIÓN 3: VERIFICADOR DE TRANSACCIONES EN CUSTODIA / IDEMPOTENCIA
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Consultar Estado de Transacción',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Verifica si una operación en TIMEOUT o con interrupción de red fue procesada antes de volver a ejecutarla.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _txLookupCtrl,
                              inputFormatters:
                                  AppInputFormatters.noSpaces(maxLength: 100),
                              decoration: const InputDecoration(
                                labelText: 'Folio o Clave de Idempotencia',
                                hintText: 'Ej. tx-gp-... o folio UUID',
                                prefixIcon: Icon(Icons.receipt_outlined),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton.icon(
                            onPressed: purchase.isCheckingStatus
                                ? null
                                : () async {
                                    final key = _txLookupCtrl.text.trim();
                                    if (key.isEmpty) return;
                                    final res = await purchase
                                        .verifyTransactionRealStatus(
                                      customFolioOrKey: key,
                                      onBalanceUpdated:
                                          auth.updateSelectedAccountBalance,
                                    );
                                    if (!context.mounted) return;
                                    if (res != null) {
                                      ProductEntity? matchedProduct;
                                      try {
                                        final products = context
                                            .read<CatalogProvider>()
                                            .allProducts;
                                        final prodName = (res.nombreProducto ?? '')
                                            .trim()
                                            .toLowerCase();
                                        if (prodName.isNotEmpty) {
                                          matchedProduct = products
                                              .cast<ProductEntity?>()
                                              .firstWhere(
                                                (p) =>
                                                    p!.producto
                                                        .trim()
                                                        .toLowerCase() ==
                                                    prodName,
                                                orElse: () => null,
                                              );
                                        }
                                      } catch (_) {}
                                      await ReciboTransaccionWidget.show(
                                        context,
                                        recibo: res.toComprobanteRecibo(
                                          fallbackServiceName:
                                              matchedProduct?.servicio,
                                          fallbackProductName:
                                              matchedProduct?.producto,
                                          fallbackLogoUrl:
                                              matchedProduct?.logoUrl,
                                          fallbackLeyenda:
                                              matchedProduct?.legend,
                                        ),
                                        idServicio: matchedProduct?.idServicio,
                                      );
                                    }
                                  },
                            icon: const Icon(Icons.search_rounded),
                            label: const Text('Consultar'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            flex: 6,
            child: SelectableText(
              value,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String estatus) {
    Color bg;
    Color fg;
    String label = estatus.toUpperCase();
    if (label == 'ACTIVA') {
      bg = const Color(0xFFDCFCE7);
      fg = const Color(0xFF166534);
    } else if (label == 'BLOQUEADA') {
      bg = const Color(0xFFFEF3C7);
      fg = const Color(0xFF92400E);
    } else if (label == 'CANCELADA') {
      bg = const Color(0xFFF1F5F9);
      fg = const Color(0xFF64748B);
    } else {
      bg = const Color(0xFFF1F5F9);
      fg = const Color(0xFF475569);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
