import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/entities/product_entity.dart';
import '../../domain/entities/transaction_entity.dart';
import '../providers/auth_session_provider.dart';
import '../providers/catalog_provider.dart';
import '../providers/purchase_provider.dart';
import 'servicio_logo_widget.dart';

/// Widget reutilizable empresarial tipo Recibo / Comprobante de Transacción GestoPago.
///
/// Se utiliza tanto al finalizar el procesamiento de un pago (exitoso, rechazado 422 o timeout 504)
/// como al seleccionar un registro en el Historial de Compras.
///
/// Adaptable responsivamente:
/// - En Web/Desktop: `Dialog` centrado con `ConstrainedBox(maxWidth: 440)`.
/// - En Móvil: `showModalBottomSheet(isScrollControlled: true)` o `Dialog` con `SingleChildScrollView`.
class ReciboTransaccionWidget extends StatefulWidget {
  final ComprobanteReciboEntity recibo;
  final int? idServicio;
  final VoidCallback? onClose;
  final Widget? extraAction;

  const ReciboTransaccionWidget({
    super.key,
    required this.recibo,
    this.idServicio,
    this.onClose,
    this.extraAction,
  });

  /// Muestra el recibo responsivamente adaptado a la plataforma (Web/Desktop o Móvil).
  static Future<void> show(
    BuildContext context, {
    required ComprobanteReciboEntity recibo,
    int? idServicio,
    Widget? extraAction,
    VoidCallback? onClose,
  }) {
    final isDesktopOrWeb = kIsWeb || MediaQuery.of(context).size.width >= 600;

    if (isDesktopOrWeb) {
      return showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              child: ReciboTransaccionWidget(
                recibo: recibo,
                idServicio: idServicio,
                extraAction: extraAction,
                onClose: onClose ?? () => Navigator.of(ctx).pop(),
              ),
            ),
          ),
        ),
      );
    }

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: ReciboTransaccionWidget(
            recibo: recibo,
            idServicio: idServicio,
            extraAction: extraAction,
            onClose: onClose ?? () => Navigator.of(ctx).pop(),
          ),
        ),
      ),
    );
  }

  /// Formatea fechas de forma determinista y legible en español.
  static String formatFechaEspanol(DateTime? dt, {bool includeSeconds = true}) {
    if (dt == null) return 'N/A';
    const meses = [
      'ene', 'feb', 'mar', 'abr', 'may', 'jun',
      'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
    ];
    final dia = dt.day.toString().padLeft(2, '0');
    final mes = meses[dt.month - 1];
    final anio = dt.year;
    final hour12 = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final hourStr = hour12.toString().padLeft(2, '0');
    final minStr = dt.minute.toString().padLeft(2, '0');
    final secStr = dt.second.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'p.m.' : 'a.m.';

    if (includeSeconds) {
      return '$dia $mes $anio, $hourStr:$minStr:$secStr $period';
    }
    return '$dia $mes $anio, $hourStr:$minStr $period';
  }

  @override
  State<ReciboTransaccionWidget> createState() => _ReciboTransaccionWidgetState();
}

class _ReciboTransaccionWidgetState extends State<ReciboTransaccionWidget> {
  late bool _emailSent;
  late String? _currentCorreo;
  bool _isResending = false;

  @override
  void initState() {
    super.initState();
    _emailSent = widget.recibo.reciboEnviadoPorCorreo;
    _currentCorreo = widget.recibo.correoNotificacion;
  }

  String _resolveEffectiveEmail(BuildContext ctx) {
    if (_currentCorreo != null && _currentCorreo!.trim().isNotEmpty) {
      return _currentCorreo!.trim();
    }
    try {
      final auth = Provider.of<AuthSessionProvider>(ctx, listen: false);
      final email = auth.currentUser?.correo ?? auth.clienteProfile?.correo;
      if (email != null && email.trim().isNotEmpty) {
        return email.trim();
      }
    } catch (_) {}
    return '';
  }

  Future<void> _handleResendEmail([String? customEmail]) async {
    if (_isResending) return;
    setState(() => _isResending = true);

    try {
      PurchaseProvider? provider;
      try {
        provider = Provider.of<PurchaseProvider>(context, listen: false);
      } catch (_) {
        provider = null;
      }

      final targetEmail = customEmail?.trim() ?? _resolveEffectiveEmail(context);

      bool success = false;
      if (provider != null) {
        success = await provider.resendReceiptEmail(
          folio: widget.recibo.folio,
          correo: targetEmail.isNotEmpty ? targetEmail : null,
        );
      }

      if (mounted) {
        setState(() {
          _isResending = false;
          if (success) {
            _emailSent = true;
            if (targetEmail.isNotEmpty) {
              _currentCorreo = targetEmail;
            }
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor:
                success ? AppTheme.emeraldSuccess : AppTheme.royalBlue,
            content: Text(
              success
                  ? 'Comprobante enviado a: ${targetEmail.isNotEmpty ? targetEmail : "tu correo registrado"}'
                  : 'Solicitud de envío de comprobante despachada',
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isResending = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.crimsonError,
            content: Text('Error al enviar el comprobante: $e'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _promptChangeEmail(BuildContext ctx, String currentEmail) async {
    final emailController = TextEditingController(text: currentEmail);
    final formKey = GlobalKey<FormState>();

    final chosenEmail = await showDialog<String>(
      context: ctx,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.mail_outline_rounded, color: AppTheme.royalBlue, size: 22),
            SizedBox(width: 8),
            Text('Enviar a otro correo', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ],
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Ingresa la dirección de correo a la que deseas enviar este comprobante digital:',
                style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Correo electrónico *',
                  hintText: 'ejemplo@outlook.com',
                  prefixIcon: Icon(Icons.alternate_email_rounded, size: 18),
                  isDense: true,
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Ingresa un correo electrónico';
                  }
                  final emailRegex =
                      RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
                  if (!emailRegex.hasMatch(val.trim())) {
                    return 'Formato de correo no válido';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(null),
            child: const Text('Cancelar'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(dialogCtx).pop(emailController.text.trim());
              }
            },
            icon: const Icon(Icons.send_rounded, size: 16),
            label: const Text('Enviar'),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.royalBlue),
          ),
        ],
      ),
    );

    if (chosenEmail != null && chosenEmail.isNotEmpty && mounted) {
      await _handleResendEmail(chosenEmail);
    }
  }

  String _resolveProductLegend(
    BuildContext ctx,
    ComprobanteReciboEntity recibo,
    int resolvedServiceId,
  ) {
    final direct = sanitizeProductLegend(recibo.leyenda);
    if (direct != null) return direct;
    try {
      final products = Provider.of<CatalogProvider>(ctx, listen: false).allProducts;
      final prodName = recibo.nombreProducto.trim().toLowerCase();
      ProductEntity? matched;
      for (final p in products) {
        if (p.producto.trim().toLowerCase() == prodName &&
            (resolvedServiceId <= 0 || p.idServicio == resolvedServiceId)) {
          matched = p;
          break;
        }
      }
      matched ??= products.cast<ProductEntity?>().firstWhere(
            (p) => p!.producto.trim().toLowerCase() == prodName,
            orElse: () => null,
          );
      final fromCatalog = sanitizeProductLegend(matched?.legend);
      if (fromCatalog != null) return fromCatalog;
    } catch (_) {}
    return 'Servicio operado vía GestoPago. Conserva este comprobante para cualquier aclaración.';
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat =
        NumberFormat.currency(locale: 'es_MX', symbol: '\$');
    final recibo = widget.recibo;
    final isExitosa = recibo.isExitosa;
    final isRechazada = recibo.isRechazada;
    final isTimeout = recibo.isTimeout;

    final Color primaryStatusColor = isExitosa
        ? AppTheme.emeraldSuccess
        : (isTimeout ? AppTheme.amberWarning : AppTheme.crimsonError);

    final Color statusBgLight = isExitosa
        ? const Color(0xFFDCFCE7)
        : (isTimeout ? const Color(0xFFFEF3C7) : const Color(0xFFFEE2E2));

    final IconData statusIcon = isExitosa
        ? Icons.check_circle_rounded
        : (isTimeout ? Icons.access_time_filled_rounded : Icons.cancel_rounded);

    final resolvedServiceId = widget.idServicio ?? _extractIdFromUrl(recibo.logoUrl);
    final displayUpc = normalizeAlphanumericUpc10(
      recibo.upc,
      seed: recibo.folio,
    );
    final productLegend = _resolveProductLegend(
      context,
      recibo,
      resolvedServiceId,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: primaryStatusColor.withValues(alpha: 0.35),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. ÍCONO SUPERIOR SEGÚN ESTADO
          Center(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: statusBgLight,
                shape: BoxShape.circle,
                border: Border.all(
                  color: primaryStatusColor.withValues(alpha: 0.4),
                  width: 2,
                ),
              ),
              child: Icon(
                statusIcon,
                color: primaryStatusColor,
                size: 38,
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 2. TÍTULO: tituloRecibo
          Text(
            recibo.tituloRecibo,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.8,
              color: primaryStatusColor,
            ),
          ),
          const SizedBox(height: 8),

          // 3. MONTO DESTACADO: $monto.00 MXN
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Text(
                '${currencyFormat.format(recibo.monto)} ${recibo.moneda}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.textPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Banner de Notificación por Correo (Brevo)
          Builder(
            builder: (ctx) {
              final effectiveEmail = _resolveEffectiveEmail(ctx);
              if (effectiveEmail.isEmpty) return const SizedBox.shrink();

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: _emailSent
                      ? const Color(0xFFECFDF5)
                      : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _emailSent
                        ? const Color(0xFFA7F3D0)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _emailSent
                          ? Icons.mark_email_read_rounded
                          : Icons.forward_to_inbox_rounded,
                      size: 17,
                      color: _emailSent
                          ? AppTheme.emeraldSuccess
                          : AppTheme.royalBlue,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _emailSent
                            ? 'Comprobante enviado a: $effectiveEmail'
                            : 'Destinatario: $effectiveEmail',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: _emailSent
                              ? const Color(0xFF065F46)
                              : AppTheme.textPrimary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    InkWell(
                      onTap: () => _promptChangeEmail(ctx, effectiveEmail),
                      borderRadius: BorderRadius.circular(6),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        child: Icon(
                          Icons.edit_outlined,
                          size: 15,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          // 4. LOGO Y NOMBRE DEL SERVICIO (con ServicioLogoWidget)
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.cardBorder),
            ),
            child: Row(
              children: [
                ServicioLogoWidget(
                  idServicio: resolvedServiceId,
                  nombreServicio: recibo.nombreServicio,
                  fallbackLogoUrl: recibo.logoUrl,
                  size: 40,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recibo.nombreServicio,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      Text(
                        recibo.nombreProducto,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, thickness: 1),
          const SizedBox(height: 10),

          // 5. FILAS CLAVE-VALOR ALINEADAS (exactamente 9 filas)
          _buildDetailRow(
            'Folio:',
            recibo.folio,
            isMono: true,
            isCopiable: true,
            context: context,
          ),
          _buildDetailRow(
            'Servicio:',
            recibo.nombreProducto.isNotEmpty
                ? recibo.nombreProducto
                : recibo.nombreServicio,
          ),
          _buildDetailRow('Referencia:', recibo.referencia),
          _buildDetailRow('Cuenta de cargo:', recibo.cuentaCargoEnmascarada),
          _buildDetailRow(
            'UPC:',
            displayUpc,
            isMono: true,
            isCopiable: true,
            context: context,
          ),
          _buildDetailRow(
            'Autorización:',
            recibo.autorizacion,
            valueColor: isRechazada
                ? AppTheme.crimsonError
                : (isExitosa ? AppTheme.emeraldSuccess : null),
            isBold: true,
            isMono: true,
          ),
          _buildDetailRow(
            'Fecha de envío:',
            ReciboTransaccionWidget.formatFechaEspanol(recibo.fechaEnvio, includeSeconds: true),
          ),
          _buildDetailRow(
            'Fecha:',
            ReciboTransaccionWidget.formatFechaEspanol(recibo.fecha, includeSeconds: false),
          ),

          // Fila Estado
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Expanded(
                  flex: 4,
                  child: Text(
                    'Estado:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 6,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: statusBgLight,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: primaryStatusColor.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        recibo.estado,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: primaryStatusColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Leyenda informativa del producto
          Container(
            key: const Key('recibo_leyenda_producto'),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFCBD5E1)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.description_outlined,
                  size: 15,
                  color: AppTheme.royalBlue,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Leyenda del producto:',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.royalBlue,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        productLegend,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textPrimary,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // 6. PIE DEL COMPROBANTE: Respuesta del proveedor
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isRechazada
                  ? const Color(0xFFFEF2F2)
                  : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isRechazada
                    ? const Color(0xFFFECACA)
                    : const Color(0xFFE2E8F0),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  isRechazada
                      ? Icons.info_outline_rounded
                      : Icons.chat_bubble_outline_rounded,
                  size: 15,
                  color: isRechazada
                      ? AppTheme.crimsonError
                      : AppTheme.textSecondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Respuesta del proveedor: ${sanitizeProviderMessage(recibo.respuestaProveedor.isNotEmpty ? recibo.respuestaProveedor : (recibo.mensajeProveedor.isNotEmpty ? recibo.mensajeProveedor : "Operación procesada"))}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: isRechazada
                          ? const Color(0xFF991B1B)
                          : AppTheme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // 7. BOTÓN CERRAR + ACCIÓN EXTRA / REENVIAR POR CORREO
          Row(
            children: [
              if (widget.extraAction != null) ...[
                Expanded(child: widget.extraAction!),
                const SizedBox(width: 10),
              ] else if (recibo.correoNotificacion != null &&
                  recibo.correoNotificacion!.trim().isNotEmpty) ...[
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('recibo_reenviar_correo_button'),
                    onPressed: _isResending ? null : _handleResendEmail,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: BorderSide(
                        color: _emailSent
                            ? AppTheme.emeraldSuccess
                            : AppTheme.royalBlue,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: _isResending
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            _emailSent
                                ? Icons.mark_email_read_rounded
                                : Icons.forward_to_inbox_rounded,
                            size: 16,
                            color: _emailSent
                                ? AppTheme.emeraldSuccess
                                : AppTheme.royalBlue,
                          ),
                    label: Text(
                      _isResending
                          ? 'Enviando...'
                          : (_emailSent ? 'Reenviar' : 'Enviar correo'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _emailSent
                            ? AppTheme.emeraldSuccess
                            : AppTheme.royalBlue,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: ElevatedButton(
                  key: const Key('recibo_cerrar_button'),
                  onPressed: widget.onClose ?? () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.royalBlue,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  child: const Text(
                    'Cerrar',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(
    String label,
    String value, {
    Color? valueColor,
    bool isBold = false,
    bool isMono = false,
    bool isCopiable = false,
    BuildContext? context,
  }) {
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
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 6,
            child: Row(
              children: [
                Expanded(
                  child: SelectableText(
                    value,
                    style: TextStyle(
                      fontSize: 12,
                      fontFamily: isMono ? 'monospace' : null,
                      fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
                      color: valueColor ?? AppTheme.textPrimary,
                    ),
                  ),
                ),
                if (isCopiable && context != null)
                  InkWell(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: value));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('$label copiado al portapapeles'),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4),
                      child: Icon(Icons.copy_rounded, size: 14, color: AppTheme.textSecondary),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static int _extractIdFromUrl(String url) {
    final match = RegExp(r'/(\d+)\.(png|jpg|jpeg)').firstMatch(url);
    if (match != null) {
      return int.tryParse(match.group(1) ?? '') ?? 0;
    }
    return 0;
  }
}
