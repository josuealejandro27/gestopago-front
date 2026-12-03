import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/config/app_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/validators/input_formatters.dart';
import '../../../core/validators/input_validators.dart';
import '../../../domain/entities/transaction_entity.dart';
import '../../providers/auth_session_provider.dart';
import '../../providers/history_provider.dart';
import '../../providers/purchase_provider.dart';
import '../../widgets/recibo_transaccion_widget.dart';
import '../../widgets/servicio_logo_widget.dart';

/// Hoja modal responsiva del Módulo 4: Procesamiento de Compras GestoPago.
///
/// Flujo completo empresarial:
/// 1. Selección y validación de cuenta bancaria de 16 dígitos numéricos, referencia según
///    `tipoReferencia` y PIN de seguridad.
/// 2. Generación y validación de Segundo Factor 2FA OTP vinculado a la clave de idempotencia
///    (`PropositoOtp.PAGO_SERVICIO`).
/// 3. Control contra doble clic y bloqueo de botón mientras la operación está en vuelo.
/// 4. Visualización diferenciada de resultados:
///    - Compra Exitosa (HTTP 200)
///    - Compra Rechazada (HTTP 422)
///    - Compra Pendiente en Custodia por Timeout (HTTP 504) con consulta de estado real (`/transacciones/consultar`)
///    - Error de Comunicación con verificación previa antes de reintentar.
class PurchaseModalSheet extends StatefulWidget {
  const PurchaseModalSheet({super.key});

  @override
  State<PurchaseModalSheet> createState() => _PurchaseModalSheetState();
}

class _PurchaseModalSheetState extends State<PurchaseModalSheet> {
  static const String _lockedServicePhone = '1111111111';
  static const String _lockedRechargeReference = '111111111111111';

  final _formKey = GlobalKey<FormState>();
  final _otpFormKey = GlobalKey<FormState>();

  late final TextEditingController _cuentaCtrl;
  final _telefonoCtrl = TextEditingController();
  final _referenciaCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _montoCtrl = TextEditingController(text: '10.00');

  bool _obscurePin = true;
  final _currencyFormat = NumberFormat.currency(locale: 'es_MX', symbol: '\$');

  @override
  void initState() {
    super.initState();
    final purchase = context.read<PurchaseProvider>();
    final auth = context.read<AuthSessionProvider>();
    final cuentaDefault = (purchase.numeroCuenta.trim().isNotEmpty)
        ? purchase.numeroCuenta.trim()
        : (auth.selectedCuenta?.numeroCuenta ??
            (auth.cuentas.where((c) => c.is16NumericDigits).isNotEmpty
                ? auth.cuentas.where((c) => c.is16NumericDigits).first.numeroCuenta
                : ''));
    _cuentaCtrl = TextEditingController(text: cuentaDefault);
    final isRecarga = purchase.selectedProduct?.isRecargaTelefonica ?? false;
    if (isRecarga) {
      _telefonoCtrl.text = '';
      _referenciaCtrl.text = _lockedRechargeReference;
    } else {
      _telefonoCtrl.text = _lockedServicePhone;
      _referenciaCtrl.text = '';
    }
    if ((purchase.selectedProduct?.precio ?? 0) > 0) {
      _montoCtrl.text = purchase.selectedProduct!.precio.toStringAsFixed(2);
    }
  }

  @override
  void dispose() {
    _cuentaCtrl.dispose();
    _telefonoCtrl.dispose();
    _referenciaCtrl.dispose();
    _pinCtrl.dispose();
    _otpCtrl.dispose();
    _montoCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitStep1RequestOtp() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final purchase = context.read<PurchaseProvider>();
    final customMonto = (purchase.selectedProduct?.precio ?? 0) <= 0
        ? double.tryParse(_montoCtrl.text.trim())
        : null;
    final isRecarga = purchase.selectedProduct?.isRecargaTelefonica ?? false;
    final efectivoReferencia =
        isRecarga ? _telefonoCtrl.text.trim() : _referenciaCtrl.text.trim();

    await purchase.initiatePurchase2faChallenge(
      numeroCuenta: _cuentaCtrl.text.trim(),
      referencia: efectivoReferencia,
      pin: _pinCtrl.text,
      upc: null,
      customMonto: customMonto,
    );
  }

  Future<void> _submitStep2VerifyOtpAndPay() async {
    FocusScope.of(context).unfocus();
    if (!_otpFormKey.currentState!.validate()) return;

    final purchase = context.read<PurchaseProvider>();
    final auth = context.read<AuthSessionProvider>();
    final history = context.read<HistoryProvider>();

    final result = await purchase.confirm2faAndExecutePurchase(
      otpCode: _otpCtrl.text.trim(),
      onBalanceUpdated: (nuevoSaldo) {
        auth.updateSelectedAccountBalance(nuevoSaldo);
      },
    );

    // Actualiza el historial inmediatamente después de cualquier intento de compra (exitosa o rechazada)
    history.loadHistory(page: 0);

    if (result != null && result.isExitosa && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Compra exitosa registrada con folio ${result.folioProveedor ?? result.folio}',
          ),
          backgroundColor: AppTheme.emeraldSuccess,
        ),
      );
    }
  }

  void _showReferenciaHelpModal(
    BuildContext context, {
    required int idServicio,
    required String nombreServicio,
  }) {
    final appConfig = context.read<AppConfig>();
    final imgUrl = '${appConfig.baseUrl}/gestopago/referencia/$idServicio';

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.help_outline_rounded, color: AppTheme.royalBlue),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Referencia para $nombreServicio',
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Consulta en tu recibo o factura la ubicación de la referencia o número de contrato requeridos:',
                  style:
                      TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    imgUrl,
                    fit: BoxFit.contain,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) => Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.cardBorder),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.image_not_supported_outlined,
                            size: 44,
                            color: Color(0xFF94A3B8),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'No hay imagen de referencia disponible para el servicio #$idServicio.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final purchase = context.watch<PurchaseProvider>();
    final auth = context.watch<AuthSessionProvider>();
    final product = purchase.selectedProduct;

    if (product == null) {
      return const SizedBox.shrink();
    }

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 620,
          maxHeight: MediaQuery.of(context).size.height * 0.92,
        ),
        child: Container(
          margin: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 20,
              bottom: MediaQuery.of(context).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Encabezado del modal
                Row(
                  children: [
                    ServicioLogoWidget(
                      idServicio: product.idServicio,
                      nombreServicio: product.servicio,
                      fallbackLogoUrl: product.logoUrl,
                      size: 44,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.producto,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            product.precio > 0
                                ? '${product.servicio} • ${_currencyFormat.format(product.precio)} MXN'
                                : '${product.servicio} • Monto Variable',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.royalBlue,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: purchase.isSubmitting
                          ? null
                          : () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Mensaje de error general si ocurrió (se omite si fue rechazada para evitar duplicidad con el comprobante)
                if (purchase.errorMessage != null &&
                    purchase.stage != PurchaseStage.completedRejected) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: AppTheme.crimsonError,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            sanitizeProviderMessage(purchase.errorMessage!),
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF991B1B),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Contenido según la etapa de la compra
                switch (purchase.stage) {
                  PurchaseStage.formInput => _buildStage1Form(purchase, auth),
                  PurchaseStage.awaiting2faOtp ||
                  PurchaseStage.processingPayment =>
                    _buildStage2OtpAuthorization(purchase),
                  PurchaseStage.completedSuccess =>
                    _buildResultSuccess(purchase.lastResult!),
                  PurchaseStage.completedRejected =>
                    _buildResultRejected(purchase),
                  PurchaseStage.custodyTimeout =>
                    _buildResultCustodyTimeout(purchase, auth),
                  PurchaseStage.communicationError =>
                    _buildResultCommunicationError(purchase, auth),
                },
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStage1Form(
    PurchaseProvider purchase,
    AuthSessionProvider auth,
  ) {
    final product = purchase.selectedProduct!;
    final isRecarga = product.isRecargaTelefonica;
    final numericAccounts =
        auth.cuentas.where((c) => c.is16NumericDigits).toList();

    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (numericAccounts.isNotEmpty) ...[
            DropdownButtonFormField<String>(
              initialValue: numericAccounts.any(
                (c) => c.numeroCuenta == _cuentaCtrl.text.trim(),
              )
                  ? _cuentaCtrl.text.trim()
                  : numericAccounts.first.numeroCuenta,
              isExpanded: true,
              isDense: false,
              itemHeight: null,
              decoration: const InputDecoration(
                labelText: 'Seleccionar Cuenta Bancaria (16 dígitos)',
                prefixIcon: Icon(Icons.credit_card_rounded),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
              items: numericAccounts
                  .map(
                    (c) => DropdownMenuItem<String>(
                      value: c.numeroCuenta,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.numeroCuenta,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Saldo: ${_currencyFormat.format(c.saldo)} MXN',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.emeraldSuccess,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() => _cuentaCtrl.text = val);
                }
              },
            ),
            const SizedBox(height: 12),
          ],

          TextFormField(
            key: const Key('purchase_account_field'),
            controller: _cuentaCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: AppInputFormatters.digitsOnly(maxLength: 16),
            decoration: const InputDecoration(
              labelText: 'Número de Cuenta Cargo (16 dígitos numéricos) *',
              hintText: '1234567890123456',
              prefixIcon: Icon(Icons.account_balance_rounded),
              helperText: 'Solo acepta números (exactamente 16 dígitos).',
            ),
            validator: InputValidators.validateBankAccount16Digits,
          ),
          const SizedBox(height: 14),

          TextFormField(
            key: const Key('purchase_phone_field'),
            controller: _telefonoCtrl,
            enabled: isRecarga,
            readOnly: !isRecarga,
            keyboardType: TextInputType.phone,
            inputFormatters: AppInputFormatters.digitsOnly(maxLength: 10),
            decoration: InputDecoration(
              labelText: isRecarga
                  ? 'Número de Teléfono (10 dígitos) *'
                  : 'Número de Teléfono (Automático)',
              hintText: isRecarga ? 'Ej. 5512345678' : '1111111111',
              prefixIcon: const Icon(Icons.phone_iphone_rounded),
              suffixIcon: isRecarga
                  ? null
                  : const Icon(
                      Icons.lock_outline_rounded,
                      size: 18,
                      color: AppTheme.textSecondary,
                    ),
              filled: !isRecarga,
              fillColor: isRecarga ? null : const Color(0xFFF1F5F9),
              helperText: isRecarga
                  ? 'Ingresa los 10 dígitos del número celular a recargar.'
                  : 'Fijo en 1111111111 para pago de servicios (no editable).',
              helperMaxLines: 2,
            ),
            validator: isRecarga
                ? (val) => InputValidators.validatePhone10Digits(
                      val,
                      fieldName: 'El número telefónico',
                    )
                : null,
          ),
          const SizedBox(height: 14),

          TextFormField(
            key: const Key('purchase_reference_field'),
            controller: _referenciaCtrl,
            enabled: !isRecarga,
            readOnly: isRecarga,
            keyboardType: TextInputType.text,
            inputFormatters: isRecarga
                ? null
                : AppInputFormatters.serviceReferenceLettersOnly(
                    maxLength: product.serviceReferenceMaxLength,
                  ),
            decoration: InputDecoration(
              labelText: isRecarga
                  ? 'Referencia del Servicio (Automática)'
                  : '${product.serviceReferenceLabel} *',
              hintText: isRecarga
                  ? _lockedRechargeReference
                  : product.serviceReferenceHint,
              prefixIcon: const Icon(Icons.receipt_long_outlined),
              suffixIcon: isRecarga
                  ? const Icon(
                      Icons.lock_outline_rounded,
                      size: 18,
                      color: AppTheme.textSecondary,
                    )
                  : null,
              filled: isRecarga,
              fillColor: isRecarga ? const Color(0xFFF1F5F9) : null,
              helperText: isRecarga
                  ? 'Rellenada automáticamente con unos para recargas (no editable).'
                  : 'Solo letras A-Z (sin números ni espacios), entre ${product.serviceReferenceMinLength} y ${product.serviceReferenceMaxLength} caracteres.',
              helperMaxLines: 2,
            ),
            validator: isRecarga
                ? null
                : (val) => InputValidators.validateServiceReferenceLetters(
                      val,
                      minLength: product.serviceReferenceMinLength,
                      maxLength: product.serviceReferenceMaxLength,
                    ),
          ),
          if (product.showAyuda) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _showReferenciaHelpModal(
                  context,
                  idServicio: product.idServicio,
                  nombreServicio: product.servicio,
                ),
                icon: const Icon(Icons.help_outline_rounded, size: 18),
                label: const Text('¿Dónde encuentro mi referencia?'),
              ),
            ),
          ],
          const SizedBox(height: 14),

          if (product.precio <= 0) ...[
            TextFormField(
              key: const Key('purchase_monto_field'),
              controller: _montoCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
              ],
              decoration: const InputDecoration(
                labelText: 'Monto a Pagar (MXN) *',
                hintText: 'Ej. 150.00',
                prefixIcon: Icon(Icons.attach_money_rounded),
                helperText: 'Ingresa el monto del recibo o servicio a liquidar.',
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'El monto es obligatorio para este servicio';
                }
                final m = double.tryParse(val.trim());
                if (m == null || m <= 0) {
                  return 'Ingresa un monto válido mayor a 0';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
          ],

          TextFormField(
            key: const Key('purchase_pin_field'),
            controller: _pinCtrl,
            obscureText: _obscurePin,
            inputFormatters: [
              LengthLimitingTextInputFormatter(100),
            ],
            decoration: InputDecoration(
              labelText: 'PIN / Contraseña de Autorización Bancaria *',
              hintText: 'Ingresa tu contraseña/PIN de seguridad',
              prefixIcon: const Icon(Icons.password_rounded),
              helperText:
                  'Bloqueo preventivo tras 3 intentos fallidos.',
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePin
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () => setState(() => _obscurePin = !_obscurePin),
              ),
            ),
            validator: InputValidators.validateSecurityPin,
          ),
          const SizedBox(height: 20),

          ElevatedButton.icon(
            key: const Key('purchase_request_otp_button'),
            onPressed: purchase.isSubmitting ? null : _submitStep1RequestOtp,
            icon: purchase.isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.security_rounded),
            label: Text(
              purchase.isSubmitting
                  ? 'Generando desafío 2FA...'
                  : 'Confirmar Intención y Solicitar Código 2FA',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStage2OtpAuthorization(PurchaseProvider purchase) {
    final challenge = purchase.paymentOtpChallenge;
    final isProcessing = purchase.isSubmitting ||
        purchase.stage == PurchaseStage.processingPayment;

    return Form(
      key: _otpFormKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.verified_user_rounded,
                      color: AppTheme.royalBlue,
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Autorización 2FA de Operación Comercial',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppTheme.royalBlue,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Ingresa el código de 6 dígitos enviado a tu correo (${challenge?.correoDestino ?? "registrado"}) para autorizar el cargo de ${_currencyFormat.format(purchase.monto > 0 ? purchase.monto : purchase.selectedProduct!.precio)} MXN a la referencia ${purchase.referencia}.',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          TextFormField(
            key: const Key('purchase_otp_field'),
            controller: _otpCtrl,
            enabled: !isProcessing,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: 8,
            ),
            inputFormatters: AppInputFormatters.digitsOnly(maxLength: 6),
            decoration: const InputDecoration(
              labelText: 'Código de Verificación (6 dígitos) *',
              hintText: '000000',
              prefixIcon: Icon(Icons.lock_clock_rounded),
            ),
            validator: InputValidators.validateOtpCode,
          ),

          const SizedBox(height: 18),
          // Botón con bloqueo estricto contra doble clic
          ElevatedButton.icon(
            key: const Key('purchase_execute_button'),
            onPressed: isProcessing ? null : _submitStep2VerifyOtpAndPay,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.emeraldSuccess,
            ),
            icon: isProcessing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.payments_rounded),
            label: Text(
              isProcessing
                  ? 'Procesando compra...'
                  : 'Confirmar y Ejecutar Compra',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultSuccess(PagoResultEntity result) {
    final purchase = context.read<PurchaseProvider>();
    final product = purchase.selectedProduct;
    final recibo = result.toComprobanteRecibo(
      fallbackServiceName: product?.servicio,
      fallbackProductName: product?.producto,
      fallbackLogoUrl: product?.logoUrl,
      fallbackReference: purchase.referencia,
      fallbackUpc: product?.upc,
      fallbackLeyenda: product?.legend,
    );
    return ReciboTransaccionWidget(
      recibo: recibo,
      idServicio: product?.idServicio,
      onClose: () => Navigator.of(context).pop(),
    );
  }

  Widget _buildResultRejected(PurchaseProvider purchase) {
    final product = purchase.selectedProduct;
    final res = purchase.lastResult;
    final recibo = res != null
        ? res.toComprobanteRecibo(
            fallbackServiceName: product?.servicio,
            fallbackProductName: product?.producto,
            fallbackLogoUrl: product?.logoUrl,
            fallbackReference: purchase.referencia,
            fallbackUpc: product?.upc,
            fallbackLeyenda: product?.legend,
          )
        : ComprobanteReciboEntity(
            tituloRecibo: 'PAGO RECHAZADO',
            folio: purchase.currentIdempotencyKey,
            numeroCuenta: purchase.numeroCuenta,
            cuentaCargoEnmascarada: purchase.numeroCuenta.length >= 4
                ? '************${purchase.numeroCuenta.substring(purchase.numeroCuenta.length - 4)}'
                : purchase.numeroCuenta,
            monto: purchase.monto > 0 ? purchase.monto : (product?.precio ?? 0.0),
            moneda: 'MXN',
            estado: 'RECHAZADA',
            nombreServicio: product?.servicio ?? 'Servicio GestoPago',
            nombreProducto: product?.producto ?? 'Operación de Pago',
            logoUrl: product?.logoUrl ?? '',
            referencia: purchase.referencia,
            upc: normalizeAlphanumericUpc10(
              null,
              seed: purchase.currentIdempotencyKey,
            ),
            autorizacion: '-1',
            codigoRespuestaProveedor: '-1',
            respuestaProveedor: sanitizeProviderMessage(purchase.errorMessage ??
                'No se pudo completar el pago con el proveedor Gestopago (-1)'),
            mensajeProveedor: sanitizeProviderMessage(purchase.errorMessage ?? ''),
            fechaEnvio: DateTime.now(),
            fecha: DateTime.now(),
            leyenda: sanitizeProductLegend(product?.legend),
          );

    return ReciboTransaccionWidget(
      recibo: recibo,
      idServicio: product?.idServicio,
      onClose: () => Navigator.of(context).pop(),
      extraAction: OutlinedButton(
        onPressed: purchase.returnToFormKeepingNewKey,
        child: const Text('Modificar Datos'),
      ),
    );
  }

  /// Panel crítico para el escenario de evaluación de TIMEOUT (HTTP 504):
  /// Impide duplicar cobros y obliga a verificar el estado real con `/transacciones/consultar`.
  Widget _buildResultCustodyTimeout(
    PurchaseProvider purchase,
    AuthSessionProvider auth,
  ) {
    final res = purchase.lastResult;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF59E0B), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(
                Icons.hourglass_top_rounded,
                color: AppTheme.amberWarning,
                size: 30,
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TIEMPO DE ESPERA AGOTADO (COMPRA PENDIENTE EN CUSTODIA)',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF92400E),
                      ),
                    ),
                    Text(
                      'Protección Anti-Doble-Cobro activada',
                      style: TextStyle(fontSize: 12, color: Color(0xFFB45309)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Una respuesta de TIMEOUT no significa que la compra haya fallado. La operación quedó registrada en custodia con su clave de idempotencia.\n\n'
            'Por seguridad bancaria NO se generará una operación nueva hasta verificar su estado real en el servidor.',
            style: TextStyle(
              fontSize: 13,
              color: Color(0xFF78350F),
              height: 1.4,
            ),
          ),
          const Divider(height: 20),
          _buildReceiptRow(
            'Clave de Idempotencia en Custodia',
            purchase.currentIdempotencyKey,
          ),
          if (res?.folio.isNotEmpty == true)
            _buildReceiptRow('Folio en Custodia', res!.folio),
          _buildReceiptRow(
            'Leyenda del producto',
            sanitizeProductLegend(purchase.selectedProduct?.legend) ??
                'Servicio operado vía GestoPago. Conserva este comprobante para cualquier aclaración.',
          ),
          const SizedBox(height: 16),

          ElevatedButton.icon(
            key: const Key('verify_timeout_status_button'),
            onPressed: purchase.isCheckingStatus
                ? null
                : () => purchase.verifyTransactionRealStatus(
                      onBalanceUpdated: auth.updateSelectedAccountBalance,
                    ),
            icon: purchase.isCheckingStatus
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.manage_search_rounded),
            label: Text(
              purchase.isCheckingStatus
                  ? 'Consultando estado en servidor...'
                  : 'Verificar Estado de la Transacción',
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: purchase.isSubmitting
                ? null
                : () => purchase.retryIdempotentOperation(
                      onBalanceUpdated: auth.updateSelectedAccountBalance,
                    ),
            icon: const Icon(Icons.replay_rounded),
            label: const Text('Reintentar Pago'),
          ),
        ],
      ),
    );
  }

  Widget _buildResultCommunicationError(
    PurchaseProvider purchase,
    AuthSessionProvider auth,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFCA5A5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(
                Icons.wifi_off_rounded,
                color: AppTheme.crimsonError,
                size: 28,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'INTERRUPCIÓN DE CONEXIÓN DETECTADA',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF991B1B),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Se interrumpió la comunicación con el servidor durante el envío. Antes de reintentar, verifica si la transacción fue registrada con tu clave de idempotencia.',
            style: TextStyle(fontSize: 13, color: Color(0xFF7F1D1D)),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: purchase.isCheckingStatus
                ? null
                : () => purchase.verifyTransactionRealStatus(
                      onBalanceUpdated: auth.updateSelectedAccountBalance,
                    ),
            icon: const Icon(Icons.search_rounded),
            label: const Text('Consultar Estado'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: purchase.isSubmitting
                ? null
                : () => purchase.retryIdempotentOperation(
                      onBalanceUpdated: auth.updateSelectedAccountBalance,
                    ),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Reintentar Pago'),
          ),
        ],
      ),
    );
  }

  Widget _buildReceiptRow(String label, String value) {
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
                fontSize: 12.5,
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            flex: 5,
            child: SelectableText(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
