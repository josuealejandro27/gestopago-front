import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/config/app_config.dart';

/// Widget reutilizable para renderizar el logotipo oficial del servicio
/// consumiendo el proxy con CORS habilitado del backend Spring Boot:
/// `$apiBaseUrl/gestopago/logo/$idServicio`.
///
/// Cumple con las directrices para Flutter Web (CORS/CanvasKit) y Móvil:
/// - `loadingBuilder`: Indicador o placeholder ligero durante la descarga.
/// - `errorBuilder`: Badge/avatar limpio con iniciales cuando la imagen no esté disponible (404/502/503).
class ServicioLogoWidget extends StatelessWidget {
  final int idServicio;
  final String nombreServicio;
  final double size;
  final String? fallbackLogoUrl;

  const ServicioLogoWidget({
    super.key,
    required this.idServicio,
    required this.nombreServicio,
    this.size = 48,
    this.fallbackLogoUrl,
  });

  @override
  Widget build(BuildContext context) {
    final appConfig = context.watch<AppConfig>();
    final logoEndpointUrl = idServicio > 0
        ? '${appConfig.baseUrl}/gestopago/logo/$idServicio'
        : (fallbackLogoUrl ?? '');

    final initials = extractInitials(nombreServicio);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFDBEAFE)),
      ),
      clipBehavior: Clip.antiAlias,
      child: logoEndpointUrl.isNotEmpty
          ? Image.network(
              logoEndpointUrl,
              width: size,
              height: size,
              fit: BoxFit.contain,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return Center(
                  child: SizedBox(
                    width: size * 0.4,
                    height: size * 0.4,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      value: loadingProgress.expectedTotalBytes != null
                          ? loadingProgress.cumulativeBytesLoaded /
                              loadingProgress.expectedTotalBytes!
                          : null,
                    ),
                  ),
                );
              },
              errorBuilder: (_, __, ___) => _buildFallback(initials),
            )
          : _buildFallback(initials),
    );
  }

  Widget _buildFallback(String initials) {
    return Center(
      child: Text(
        initials,
        style: TextStyle(
          color: const Color(0xFF1E3A8A),
          fontWeight: FontWeight.w800,
          fontSize: size * 0.34,
        ),
      ),
    );
  }

  static String extractInitials(String raw) {
    final cleaned = raw.trim();
    if (cleaned.isEmpty) return 'GP';
    final words =
        cleaned.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.length >= 2) {
      return '${words[0][0]}${words[1][0]}'.toUpperCase();
    }
    return cleaned.substring(0, cleaned.length >= 2 ? 2 : 1).toUpperCase();
  }
}
