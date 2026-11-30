import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/validators/input_formatters.dart';
import '../../../core/validators/input_validators.dart';
import '../../providers/auth_session_provider.dart';

/// Pantalla del Módulo 2: Autenticación Multifactor (2FA).
///
/// Valida el código numérico de 6 dígitos enviado por correo electrónico
/// al usuario mediante el proveedor Brevo.
class OtpVerificationScreen extends StatefulWidget {
  const OtpVerificationScreen({super.key});

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _otpController = TextEditingController();

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  String _formatRemainingTime(int totalSeconds) {
    if (totalSeconds <= 0) return '00:00 (Expirado)';
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<void> _submitOtp() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthSessionProvider>();
    await auth.verifyLogin2faCode(_otpController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthSessionProvider>();
    final challenge = auth.loginOtpChallenge;
    final user = auth.currentUser;
    final isExpired = auth.otpRemainingSeconds <= 0 && challenge != null;
    final targetEmail = challenge?.correoDestino ?? user?.correo ?? '';

    return Scaffold(
      backgroundColor: AppTheme.surfaceSlate,
      appBar: AppBar(
        title: const Text(
          'Verificación de Segundo Factor (2FA)',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        actions: [
          TextButton.icon(
            onPressed: auth.isLoading ? null : () => auth.logout(),
            icon: const Icon(Icons.logout_rounded, color: Colors.white70, size: 18),
            label: const Text(
              'Cancelar / Salir',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFFBFDBFE)),
                          ),
                          child: const Icon(
                            Icons.mark_email_unread_rounded,
                            color: AppTheme.royalBlue,
                            size: 36,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Autenticación Multifactor (OTP)',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Ingresa el código de 6 dígitos que enviamos a tu correo ($targetEmail).',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: AppTheme.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Indicadores de Vigencia y Límite de Intentos
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: isExpired
                              ? const Color(0xFFFEF2F2)
                              : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isExpired
                                ? const Color(0xFFFECACA)
                                : AppTheme.cardBorder,
                          ),
                        ),
                        child: Wrap(
                          spacing: 12,
                          runSpacing: 6,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.timer_outlined,
                                  size: 18,
                                  color: isExpired
                                      ? AppTheme.crimsonError
                                      : AppTheme.royalBlue,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Vigencia: ${_formatRemainingTime(auth.otpRemainingSeconds)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: isExpired
                                        ? AppTheme.crimsonError
                                        : AppTheme.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              'Máx. intentos: ${challenge?.maxIntentos ?? 3}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      if (auth.errorMessage != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(10),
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
                                  auth.errorMessage!,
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
                        key: const Key('otp_code_field'),
                        controller: _otpController,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 8,
                        ),
                        inputFormatters:
                            AppInputFormatters.digitsOnly(maxLength: 6),
                        decoration: const InputDecoration(
                          labelText: 'Código de Verificación (6 dígitos)',
                          hintText: '000000',
                          prefixIcon: Icon(Icons.pin_outlined),
                          helperText:
                              'Ingresa los 6 dígitos numéricos enviados a tu correo.',
                        ),
                        validator: InputValidators.validateOtpCode,
                        onFieldSubmitted: (_) => _submitOtp(),
                      ),
                      const SizedBox(height: 20),

                      ElevatedButton.icon(
                        key: const Key('otp_verify_button'),
                        onPressed:
                            (auth.isLoading || isExpired) ? null : _submitOtp,
                        icon: auth.isLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.verified_user_rounded),
                        label: Text(
                          auth.isLoading
                              ? 'Verificando en el servidor...'
                              : 'Validar Segundo Factor y Continuar',
                        ),
                      ),
                      const SizedBox(height: 12),

                      OutlinedButton.icon(
                        onPressed: (auth.isSendingOtp ||
                                auth.otpResendCooldownSeconds > 0)
                            ? null
                            : () {
                                _otpController.clear();
                                auth.requestLogin2faChallenge();
                              },
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: Text(
                          auth.otpResendCooldownSeconds > 0
                              ? 'Reenviar nuevo código en ${auth.otpResendCooldownSeconds}s'
                              : 'Reenviar código al correo',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
