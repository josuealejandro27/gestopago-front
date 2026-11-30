import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../providers/auth_session_provider.dart';
import '../../providers/history_provider.dart';
import '../catalog/catalog_screen.dart';
import '../history/history_screen.dart';
import '../session/session_profile_screen.dart';

/// Contenedor principal adaptativo para Web (NavigationRail lateral) y Móvil (NavigationBar inferior).
/// Solo es accesible cuando el usuario tiene una sesión JWT activa y ha completado el Segundo Factor (2FA).
class HomeShellScreen extends StatefulWidget {
  const HomeShellScreen({super.key});

  @override
  State<HomeShellScreen> createState() => _HomeShellScreenState();
}

class _HomeShellScreenState extends State<HomeShellScreen> {
  int _selectedIndex = 0;
  final _currencyFormat = NumberFormat.currency(locale: 'es_MX', symbol: '\$');

  static const List<Widget> _pages = [
    CatalogScreen(),
    HistoryScreen(),
    SessionProfileScreen(),
  ];

  void _onSelectTab(int idx) {
    setState(() => _selectedIndex = idx);
    if (idx == 1) {
      context.read<HistoryProvider>().loadHistory(page: 0);
    } else if (idx == 2) {
      context.read<AuthSessionProvider>().loadClientProfileAndAccounts();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthSessionProvider>();
    final user = auth.currentUser;
    final cuenta = auth.selectedCuenta;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktopOrTablet = constraints.maxWidth >= 820;

        return Scaffold(
          backgroundColor: AppTheme.surfaceSlate,
          appBar: AppBar(
            backgroundColor: AppTheme.primaryNavy,
            title: LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = MediaQuery.of(context).size.width < 600;
                return Row(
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
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (isCompact)
                      const Text(
                        'GestoPago',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      )
                    else
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'GestoPago Digital Commerce',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              '${user?.nombre ?? "Usuario"} • Sesión Única 2FA',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF93C5FD),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
            actions: [
              if (cuenta != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: ActionChip(
                    backgroundColor: const Color(0xFF1E293B),
                    side: const BorderSide(color: Color(0xFF334155)),
                    avatar: const Icon(
                      Icons.account_balance_rounded,
                      color: Color(0xFF34D399),
                      size: 14,
                    ),
                    label: Text(
                      MediaQuery.of(context).size.width < 600
                          ? _currencyFormat.format(cuenta.saldo)
                          : 'Saldo: ${_currencyFormat.format(cuenta.saldo)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    onPressed: () => setState(() => _selectedIndex = 2),
                  ),
                ),
              IconButton(
                key: const Key('shell_logout_button'),
                tooltip: 'Cerrar sesión de manera segura',
                onPressed: () => auth.logout(),
                icon: const Icon(Icons.logout_rounded, color: Colors.white),
              ),
              const SizedBox(width: 6),
            ],
          ),
          body: Row(
            children: [
              if (isDesktopOrTablet)
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _onSelectTab,
                  extended: constraints.maxWidth >= 1120,
                  backgroundColor: Colors.white,
                  selectedIconTheme: const IconThemeData(
                    color: AppTheme.royalBlue,
                  ),
                  selectedLabelTextStyle: const TextStyle(
                    color: AppTheme.royalBlue,
                    fontWeight: FontWeight.w700,
                  ),
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.storefront_outlined),
                      selectedIcon: Icon(Icons.storefront_rounded),
                      label: Text('Catálogo GestoPago'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.receipt_long_outlined),
                      selectedIcon: Icon(Icons.receipt_long_rounded),
                      label: Text('Historial'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.security_outlined),
                      selectedIcon: Icon(Icons.security_rounded),
                      label: Text('Sesión Única y Cuenta'),
                    ),
                  ],
                ),
              if (isDesktopOrTablet)
                const VerticalDivider(width: 1, color: AppTheme.cardBorder),
              Expanded(
                child: IndexedStack(
                  index: _selectedIndex,
                  children: _pages,
                ),
              ),
            ],
          ),
          bottomNavigationBar: isDesktopOrTablet
              ? null
              : NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _onSelectTab,
                  backgroundColor: Colors.white,
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.storefront_outlined),
                      selectedIcon: Icon(Icons.storefront_rounded),
                      label: 'Catálogo',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.receipt_long_outlined),
                      selectedIcon: Icon(Icons.receipt_long_rounded),
                      label: 'Historial',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.security_outlined),
                      selectedIcon: Icon(Icons.security_rounded),
                      label: 'Sesión y Cuenta',
                    ),
                  ],
                ),
        );
      },
    );
  }
}
