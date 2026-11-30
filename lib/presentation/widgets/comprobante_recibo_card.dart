import 'package:flutter/material.dart';
import '../../domain/entities/transaction_entity.dart';
import 'recibo_transaccion_widget.dart';

/// Componente visual oficial tipo Recibo / Comprobante de Operación Comercial GestoPago.
///
/// Delega en `ReciboTransaccionWidget` manteniendo compatibilidad hacia atrás.
class ComprobanteReciboCard extends StatelessWidget {
  final ComprobanteReciboEntity recibo;
  final VoidCallback? onClose;
  final Widget? extraAction;
  final int? idServicio;

  const ComprobanteReciboCard({
    super.key,
    required this.recibo,
    this.onClose,
    this.extraAction,
    this.idServicio,
  });

  static String formatFechaEspanol(DateTime? dt, {bool includeSeconds = true}) =>
      ReciboTransaccionWidget.formatFechaEspanol(dt, includeSeconds: includeSeconds);

  @override
  Widget build(BuildContext context) {
    return ReciboTransaccionWidget(
      recibo: recibo,
      idServicio: idServicio,
      onClose: onClose,
      extraAction: extraAction,
    );
  }
}

