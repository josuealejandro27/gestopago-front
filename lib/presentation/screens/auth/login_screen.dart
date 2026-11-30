import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/validators/input_formatters.dart';
import '../../../core/validators/input_validators.dart';
import '../../providers/auth_session_provider.dart';
import 'client_registration_screen.dart';

/// Pantalla responsiva de Inicio de Sesión (Módulo 1: Autenticación Spring Security + JWT y Sesiones Únicas).
///
/// Soporta:
/// - Credenciales compartidas para Web y Móvil (`POST /auth/login`).
/// - Correos Outlook (`@outlook.com`, `@hotmail.com`, `@live.com`), Gmail (`@gmail.com`) y corporativos.
/// - Paso obligatorio a Doble Autenticación (2FA) mediante Correo Exclusivo Brevo y Google Authenticator (TOTP).
/// - Detección y alerta de cierre de sesión remota por inicio de sesión en otro dispositivo.
/// - Acceso a registro completo de cliente bancario (`POST /clientes/agregar`).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthSessionProvider>();
      auth.clearError();
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitLogin() async {
    FocusScope.of(context).unfocus();
    final authProvider = context.read<AuthSessionProvider>();
    authProvider.clearError();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    await authProvider.login(
      correo: _emailController.text.trim(),
      password: _passwordController.text,
      confirmReplacePreviousSession: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthSessionProvider>();

    return Scaffold(
      backgroundColor: AppTheme.surfaceSlate,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryNavy,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.accentBlue,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.account_balance_wallet_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Flexible(
              child: Text(
                'GestoPago Digital Commerce',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 920;
          if (isWide) {
            return Row(
              children: [
                Expanded(
                  flex: 5,
                  child: _buildEnterpriseHeroBanner(),
                ),
                Expanded(
                  flex: 6,
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(32),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: _buildLoginCard(authProvider),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }

          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: _buildLoginCard(authProvider),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEnterpriseHeroBanner() {
    return Container(
      height: double.infinity,
      padding: const EdgeInsets.all(48),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.primaryNavy,
            AppTheme.royalBlue,
            Color(0xFF1D4ED8),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'BANCA DIGITAL Y PAGOS EN LÍNEA',
              style: TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Tu plataforma de servicios y pagos digitales',
            style: TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Paga servicios esenciales como agua, luz, telefonía e internet y realiza recargas electrónicas en segundos, con la más alta seguridad y disponibilidad desde cualquier dispositivo.',
            style: TextStyle(
              color: Color(0xFFDBEAFE),
              fontSize: 15,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 32),
          _buildFeatureBullet(
            Icons.bolt_rounded,
            'Pagos y Recargas Inmediatas',
            'Transacciones en tiempo real con confirmación instantánea y folio de autorización oficial.',
          ),
          const SizedBox(height: 16),
          _buildFeatureBullet(
            Icons.shield_rounded,
            'Doble Factor de Seguridad (2FA)',
            'Tus cuentas y operaciones respaldadas mediante verificación con código por correo y autenticador.',
          ),
          const SizedBox(height: 16),
          _buildFeatureBullet(
            Icons.devices_rounded,
            'Experiencia Fluida Web y Móvil',
            'Navegación cómoda, rápida y adaptada para su uso tanto en computadoras como en teléfonos móviles.',
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureBullet(IconData icon, String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Color(0xFFBFDBFE),
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLoginCard(AuthSessionProvider authProvider) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.lock_person_rounded,
                      color: AppTheme.royalBlue,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Iniciar Sesión',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Banner de alerta cuando la sesión anterior fue cerrada remotamente desde otro dispositivo
              if (authProvider.remoteTerminationAlert != null) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFF59E0B)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: Color(0xFFB45309),
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Control de Sesión Única (Servidor)',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF92400E),
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              authProvider.remoteTerminationAlert!,
                              style: const TextStyle(
                                color: Color(0xFF78350F),
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: authProvider.clearRemoteTerminationAlert,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Banner de error de autenticación o validación
              if (authProvider.errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: AppTheme.crimsonError,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          authProvider.errorMessage!,
                          style: const TextStyle(
                            color: Color(0xFF991B1B),
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              TextFormField(
                key: const Key('login_email_field'),
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                inputFormatters: AppInputFormatters.noSpaces(maxLength: 100),
                decoration: const InputDecoration(
                  labelText: 'Correo Electrónico',
                  hintText: 'usuario@outlook.com o usuario@gmail.com',
                  prefixIcon: Icon(Icons.alternate_email_rounded),
                  helperText:
                      'Compatible con Outlook, Hotmail, Live, Gmail y correos institucionales',
                ),
                validator: InputValidators.validateEmail,
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('login_password_field'),
                controller: _passwordController,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(100),
                ],
                onFieldSubmitted: (_) => _submitLogin(),
                decoration: InputDecoration(
                  labelText: 'Contraseña',
                  hintText: 'Mínimo 8 caracteres',
                  prefixIcon: const Icon(Icons.key_rounded),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    tooltip: _obscurePassword
                        ? 'Mostrar contraseña'
                        : 'Ocultar contraseña',
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
                validator: InputValidators.validateLoginPassword,
              ),
              const SizedBox(height: 20),

              ElevatedButton.icon(
                key: const Key('login_submit_button'),
                onPressed: authProvider.isLoading ? null : _submitLogin,
                icon: authProvider.isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.login_rounded),
                label: Text(
                  authProvider.isLoading
                      ? 'Validando credenciales...'
                      : 'Iniciar Sesión',
                ),
              ),

              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Divider(),
              ),

              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 4,
                runSpacing: 4,
                children: [
                  const Text(
                    '¿Aún no tienes cuenta bancaria?',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  TextButton.icon(
                    key: const Key('open_register_button'),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const ClientRegistrationScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                    label: const Text(
                      'Registrar Cliente',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
