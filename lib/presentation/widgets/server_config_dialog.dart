import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/config/app_config.dart';
import '../../core/security/secure_storage_service.dart';
import '../../core/validators/input_formatters.dart';

/// Diálogo para configurar en caliente la URL base del servidor backend (`prueba`)
/// y el ID de distribuidor autorizado de GestoPago.
class ServerConfigDialog extends StatefulWidget {
  const ServerConfigDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (_) => const ServerConfigDialog(),
    );
  }

  @override
  State<ServerConfigDialog> createState() => _ServerConfigDialogState();
}

class _ServerConfigDialogState extends State<ServerConfigDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _urlController;
  late final TextEditingController _distribuidorController;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final config = context.read<AppConfig>();
    _urlController = TextEditingController(text: config.baseUrl);
    _distribuidorController =
        TextEditingController(text: config.distribuidorId.toString());
  }

  @override
  void dispose() {
    _urlController.dispose();
    _distribuidorController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _errorText = null);
    if (!_formKey.currentState!.validate()) return;

    final config = context.read<AppConfig>();
    final storage = context.read<SecureStorageService>();
    final newUrl = _urlController.text.trim();
    final newDist = int.tryParse(_distribuidorController.text.trim()) ?? 83;

    try {
      config.updateServerConfig(
        newBaseUrl: newUrl,
        newDistribuidorId: newDist,
      );
      await storage.saveServerBaseUrl(config.baseUrl);
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Servidor actualizado a ${config.baseUrl} (Distribuidor ID: ${config.distribuidorId})',
            ),
            backgroundColor: const Color(0xFF059669),
          ),
        );
      }
    } catch (e) {
      setState(() => _errorText = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.dns_rounded, color: Color(0xFF1E3A8A)),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Configuración de Servidor Backend',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Define la URL del backend Spring Boot (carpeta prueba) y el ID de distribuidor GestoPago.',
                  style: TextStyle(fontSize: 13, color: Color(0xFF475569)),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _urlController,
                  inputFormatters: AppInputFormatters.noSpaces(maxLength: 200),
                  decoration: const InputDecoration(
                    labelText: 'URL Base del Backend (HTTP / HTTPS)',
                    hintText: 'https://prueba-gestopago.onrender.com',
                    prefixIcon: Icon(Icons.link_rounded),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'La URL del servidor es obligatoria';
                    }
                    final trimmed = val.trim();
                    final uri = Uri.tryParse(trimmed);
                    if (uri == null ||
                        (!trimmed.startsWith('http://') &&
                            !trimmed.startsWith('https://')) ||
                        uri.host.isEmpty) {
                      return 'Ingresa una URL válida (ej. http://localhost:8080 o https://tu-api.onrender.com)';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.cloud_done_rounded, size: 16),
                      label: const Text('Render (Producción): prueba-gestopago'),
                      onPressed: () => _urlController.text =
                          'https://prueba-gestopago.onrender.com',
                    ),
                    ActionChip(
                      label: const Text('Localhost (PC): 8080'),
                      onPressed: () =>
                          _urlController.text = 'http://localhost:8080',
                    ),
                    ActionChip(
                      label: const Text('Emulador Android: 10.0.2.2:8080'),
                      onPressed: () =>
                          _urlController.text = 'http://10.0.2.2:8080',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _distribuidorController,
                  keyboardType: TextInputType.number,
                  inputFormatters: AppInputFormatters.digitsOnly(maxLength: 6),
                  decoration: const InputDecoration(
                    labelText: 'ID Distribuidor GestoPago (Solo números)',
                    hintText: '83',
                    prefixIcon: Icon(Icons.badge_outlined),
                    helperText: 'Por defecto 83 en desarrollo local o 999 en pruebas E2E',
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'El ID de distribuidor es obligatorio';
                    }
                    final parsed = int.tryParse(val.trim());
                    if (parsed == null || parsed <= 0) {
                      return 'Ingresa un número entero positivo';
                    }
                    return null;
                  },
                ),
                if (_errorText != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _errorText!,
                    style: const TextStyle(
                      color: Color(0xFFDC2626),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton.icon(
          onPressed: _save,
          icon: const Icon(Icons.save_rounded, size: 18),
          label: const Text('Guardar'),
        ),
      ],
    );
  }
}
