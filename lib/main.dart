import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/config/app_config.dart';
import 'core/network/dio_client.dart';
import 'core/security/secure_storage_service.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/auth_session_repository_impl.dart';
import 'data/repositories/catalog_repository_impl.dart';
import 'data/repositories/client_account_repository_impl.dart';
import 'data/repositories/transaction_repository_impl.dart';
import 'presentation/providers/auth_session_provider.dart';
import 'presentation/providers/catalog_provider.dart';
import 'presentation/providers/history_provider.dart';
import 'presentation/providers/purchase_provider.dart';
import 'presentation/screens/auth/login_screen.dart';
import 'presentation/screens/auth/otp_verification_screen.dart';
import 'presentation/screens/home/home_shell_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final secureStorage = SecureStorageService();
  final savedUrl = await secureStorage.getSavedServerBaseUrl();
  final appConfig = AppConfig(initialBaseUrl: savedUrl);
  final dioClient = DioClient(
    appConfig: appConfig,
    secureStorage: secureStorage,
  );

  runApp(
    GestoPagoCommerceApp(
      appConfig: appConfig,
      secureStorage: secureStorage,
      dioClient: dioClient,
    ),
  );
}

/// Raíz de la aplicación empresarial Web y Móvil en Flutter.
/// Inyecta dependencias siguiendo Clean Architecture y protege el acceso a pantallas
/// mediante el guardián de autenticación y segundo factor (`AuthGate`).
class GestoPagoCommerceApp extends StatelessWidget {
  final AppConfig appConfig;
  final SecureStorageService secureStorage;
  final DioClient dioClient;

  const GestoPagoCommerceApp({
    super.key,
    required this.appConfig,
    required this.secureStorage,
    required this.dioClient,
  });

  @override
  Widget build(BuildContext context) {
    final authRepository = AuthSessionRepositoryImpl(
      dioClient: dioClient,
      secureStorage: secureStorage,
    );
    final clientRepository = ClientAccountRepositoryImpl(dioClient: dioClient);
    final catalogRepository = CatalogRepositoryImpl(dioClient: dioClient);
    final transactionRepository =
        TransactionRepositoryImpl(dioClient: dioClient);

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AppConfig>.value(value: appConfig),
        Provider<SecureStorageService>.value(value: secureStorage),
        Provider<DioClient>.value(value: dioClient),
        ChangeNotifierProvider<AuthSessionProvider>(
          create: (_) => AuthSessionProvider(
            authRepository: authRepository,
            clientRepository: clientRepository,
            dioClient: dioClient,
          )..initializeSession(),
        ),
        ChangeNotifierProvider<CatalogProvider>(
          create: (_) => CatalogProvider(catalogRepository: catalogRepository),
        ),
        ChangeNotifierProvider<PurchaseProvider>(
          create: (_) => PurchaseProvider(
            transactionRepository: transactionRepository,
            authRepository: authRepository,
            secureStorage: secureStorage,
            appConfig: appConfig,
          ),
        ),
        ChangeNotifierProvider<HistoryProvider>(
          create: (_) =>
              HistoryProvider(transactionRepository: transactionRepository),
        ),
      ],
      child: MaterialApp(
        title: 'GestoPago Digital Commerce',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const AuthGate(),
      ),
    );
  }
}

/// Controlador de navegación hacia rutas protegidas (Requerimiento de Seguridad):
/// - Impide el acceso al catálogo, compras e historial sin autenticación JWT válida.
/// - Exige completar el segundo factor 2FA (OTP) antes de autorizar el acceso comercial.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final authStatus =
        context.select<AuthSessionProvider, AuthStatus>((p) => p.status);

    switch (authStatus) {
      case AuthStatus.initializing:
        return const Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text(
                  'Verificando sesión única segura...',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      case AuthStatus.unauthenticated:
        return const LoginScreen();
      case AuthStatus.awaiting2faLogin:
        return const OtpVerificationScreen();
      case AuthStatus.authenticated:
        return const HomeShellScreen();
    }
  }
}
