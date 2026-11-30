import 'package:flutter/material.dart';
import 'servicio_logo_widget.dart';

/// Componente para renderizar el logotipo oficial del servicio
/// de GestoPago delegando en `ServicioLogoWidget`.
class ProductLogoBadge extends StatelessWidget {
  final String logoUrl;
  final String serviceName;
  final double size;
  final int? idServicio;

  const ProductLogoBadge({
    super.key,
    required this.logoUrl,
    required this.serviceName,
    this.size = 48,
    this.idServicio,
  });

  @override
  Widget build(BuildContext context) {
    return ServicioLogoWidget(
      idServicio: idServicio ?? _extractIdFromUrl(logoUrl),
      nombreServicio: serviceName,
      size: size,
      fallbackLogoUrl: logoUrl,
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

