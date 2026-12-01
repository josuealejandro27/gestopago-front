import 'package:dio/dio.dart';
import '../data/mexico_geography_data.dart';
import '../validators/input_validators.dart';

/// Servicio híbrido de autocompletado de Código Postal mexicano (SEPOMEX).
///
/// Consulta primero el catálogo offline instantáneo y lo enriquece en línea
/// mediante Zippopotam (`https://api.zippopotam.us/mx/{cp}`, con CORS `*`).
/// Si no hay conexión o la API externa falla, devuelve el resultado offline.
class PostalCodeLookupService {
  PostalCodeLookupService._();

  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 3),
      receiveTimeout: const Duration(seconds: 3),
    ),
  );

  /// Resuelve Estado, Municipio/Alcaldía y Colonias para un Código Postal de 5 dígitos.
  static Future<PostalCodeLookupResult?> lookup(
    String rawCp, {
    Dio? customDio,
  }) async {
    final cp = rawCp.trim();
    if (!RegExp(r'^\d{5}$').hasMatch(cp)) return null;

    final offline = MexicoGeographyData.lookupPostalCodeOffline(cp);
    final client = customDio ?? _dio;

    try {
      final response = await client.get<dynamic>(
        'https://api.zippopotam.us/mx/$cp',
      );
      if (response.statusCode == 200 && response.data is Map) {
        final data = Map<String, dynamic>.from(response.data as Map);
        final rawPlaces = data['places'];
        if (rawPlaces is List && rawPlaces.isNotEmpty) {
          final firstPlace = rawPlaces.first;
          final rawState = firstPlace is Map
              ? (firstPlace['state']?.toString() ?? '')
              : '';
          final estado =
              MexicoGeographyData.normalizeEstadoName(rawState) ??
                  offline?.estado;

          if (estado != null) {
            final onlineColonias = <String>[];
            final seen = <String>{};
            for (final item in rawPlaces) {
              if (item is! Map) continue;
              final name = (item['place name']?.toString() ?? '').trim();
              if (name.isEmpty) continue;
              if (InputValidators.validateSafeAddressOrCompany(
                    name,
                    fieldName: 'La colonia',
                  ) !=
                  null) {
                continue;
              }
              final key = MexicoGeographyData.stripAccents(name.toLowerCase());
              if (seen.add(key)) {
                onlineColonias.add(name);
              }
            }

            final municipio = _resolveMunicipio(
              estado: estado,
              onlinePlaces: onlineColonias,
              offlineFallback: offline,
            );
            final mergedColonias = MexicoGeographyData.mergeColonias(
              onlineColonias,
              MexicoGeographyData.getColonias(municipio),
            );

            return PostalCodeLookupResult(
              estado: estado,
              municipio: municipio,
              colonias: mergedColonias,
              fromOnlineApi: true,
            );
          }
        }
      }
    } catch (_) {
      // Sin conexión o timeout: se conserva el resultado offline sin interrumpir al usuario.
    }

    return offline;
  }

  static String _resolveMunicipio({
    required String estado,
    required List<String> onlinePlaces,
    required PostalCodeLookupResult? offlineFallback,
  }) {
    final validMunicipios = MexicoGeographyData.getMunicipios(estado);

    // Preferir coincidencia más larga contra el catálogo oficial de municipios del estado.
    final sortedCandidates = List<String>.from(validMunicipios)
      ..sort((a, b) => b.length.compareTo(a.length));
    for (final place in onlinePlaces) {
      final normPlace =
          MexicoGeographyData.stripAccents(place.toLowerCase());
      for (final mun in sortedCandidates) {
        final normMun = MexicoGeographyData.stripAccents(mun.toLowerCase());
        if (normPlace.contains(normMun)) {
          return mun;
        }
      }
    }

    if (offlineFallback != null &&
        offlineFallback.estado == estado &&
        validMunicipios.contains(offlineFallback.municipio)) {
      return offlineFallback.municipio;
    }

    return validMunicipios.first;
  }
}
