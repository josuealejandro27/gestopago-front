import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/product_entity.dart';
import '../../../domain/entities/transaction_entity.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/history_provider.dart';
import '../../widgets/recibo_transaccion_widget.dart';
import '../../widgets/servicio_logo_widget.dart';

/// Pantalla responsiva del Módulo 5: Historial de Compras Exitosas.
///
/// Cumple con todos los requerimientos del módulo:
/// - Consulta compras asociadas exclusivamente al usuario autenticado (Anti-IDOR en servidor).
/// - Muestra únicamente operaciones exitosas (`estado: EXITOSA`).
/// - Visualiza fecha y hora, producto adquirido, importe y referencia de transacción.
/// - Permite consultar el detalle auditado de cada operación (`POST /historial/detalle`).
/// - Organiza las operaciones cronológicamente e implementa paginación formal.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _currencyFormat = NumberFormat.currency(locale: 'es_MX', symbol: '\$');
  final _dateFormat = DateFormat('yyyy-MM-dd HH:mm:ss');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HistoryProvider>().loadHistory(page: 0);
    });
  }

  Future<void> _openOperationDetail(HistorialItemEntity item) async {
    final history = context.read<HistoryProvider>();
    final detail = await history.loadOperationDetail(item.folio) ?? item;
    if (!mounted) return;

    String? catalogLegend;
    try {
      final products = context.read<CatalogProvider>().allProducts;
      ProductEntity? matched;
      for (final p in products) {
        if (p.idProducto == detail.idProducto &&
            (detail.idServicio <= 0 || p.idServicio == detail.idServicio)) {
          matched = p;
          break;
        }
      }
      matched ??= products.cast<ProductEntity?>().firstWhere(
            (p) =>
                p!.idProducto == detail.idProducto ||
                p.producto.trim().toLowerCase() ==
                    detail.nombreProducto.trim().toLowerCase(),
            orElse: () => null,
          );
      catalogLegend = matched?.legend;
    } catch (_) {}

    await ReciboTransaccionWidget.show(
      context,
      recibo: detail.toComprobanteRecibo(fallbackLeyenda: catalogLegend),
      idServicio: item.idServicio,
    );
  }

  @override
  Widget build(BuildContext context) {
    final history = context.watch<HistoryProvider>();
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Encabezado del Historial
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 12 : 20,
            vertical: isMobile ? 10 : 16,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: AppTheme.cardBorder)),
          ),
          child: Wrap(
            spacing: isMobile ? 8 : 12,
            runSpacing: isMobile ? 8 : 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Historial de Compras',
                style: TextStyle(
                  fontSize: isMobile ? 17 : 20,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FilterChip(
                    label: const Text('Solo Exitosas'),
                    selected: history.onlySuccessful,
                    onSelected: history.setOnlySuccessful,
                    checkmarkColor: Colors.white,
                    backgroundColor: const Color(0xFFF1F5F9),
                    selectedColor: AppTheme.royalBlue,
                    side: BorderSide(
                      color: history.onlySuccessful
                          ? AppTheme.royalBlue
                          : AppTheme.cardBorder,
                    ),
                    labelStyle: TextStyle(
                      fontSize: isMobile ? 12.5 : 13,
                      fontWeight: history.onlySuccessful
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: history.onlySuccessful
                          ? Colors.white
                          : AppTheme.textPrimary,
                    ),
                    visualDensity: isMobile ? VisualDensity.compact : null,
                    materialTapTargetSize: isMobile
                        ? MaterialTapTargetSize.shrinkWrap
                        : null,
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: history.isLoading
                        ? null
                        : () => history.loadHistory(page: history.currentPage),
                    icon: Icon(
                      Icons.refresh_rounded,
                      size: isMobile ? 15 : 18,
                    ),
                    label: const Text('Actualizar'),
                    style: isMobile
                        ? OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            minimumSize: const Size(0, 32),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            visualDensity: VisualDensity.compact,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          )
                        : null,
                  ),
                ],
              ),
            ],
          ),
        ),

        // Lista de operaciones exitosas
        Expanded(
          child: _buildHistoryBody(history),
        ),

        // Controles de paginación del servidor
        if (!history.isLoading && history.operations.isNotEmpty)
          isMobile
              ? _buildMobileHistoryPaginationBar(history)
              : Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: AppTheme.cardBorder)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Página ${history.currentPage + 1} de ${history.totalPages > 0 ? history.totalPages : 1}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      Row(
                        children: [
                          OutlinedButton.icon(
                            onPressed: history.hasPreviousPage
                                ? history.previousPage
                                : null,
                            icon: const Icon(
                              Icons.chevron_left_rounded,
                              size: 18,
                            ),
                            label: const Text('Anterior'),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            onPressed:
                                history.hasNextPage ? history.nextPage : null,
                            icon: const Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                            ),
                            label: const Text('Siguiente'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
      ],
    );
  }

  Widget _buildMobileHistoryPaginationBar(HistoryProvider history) {
    final totalPages = history.totalPages > 0 ? history.totalPages : 1;

    ButtonStyle compactPageButtonStyle(bool enabled) {
      return OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        minimumSize: const Size(0, 30),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
        side: BorderSide(
          color: enabled ? AppTheme.royalBlue : AppTheme.cardBorder,
          width: 1.1,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppTheme.cardBorder)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              'Página ${history.currentPage + 1} de $totalPages',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton.icon(
                onPressed: history.hasPreviousPage ? history.previousPage : null,
                icon: const Icon(Icons.chevron_left_rounded, size: 15),
                label: const Text('Anterior'),
                style: compactPageButtonStyle(history.hasPreviousPage),
              ),
              const SizedBox(width: 6),
              OutlinedButton.icon(
                onPressed: history.hasNextPage ? history.nextPage : null,
                icon: const Icon(Icons.chevron_right_rounded, size: 15),
                iconAlignment: IconAlignment.end,
                label: const Text('Siguiente'),
                style: compactPageButtonStyle(history.hasNextPage),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryBody(HistoryProvider history) {
    if (history.isLoading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 14),
            Text(
              'Consultando historial de operaciones exitosas...',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    if (history.errorMessage != null) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Container(
          padding: const EdgeInsets.all(16),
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
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  history.errorMessage!,
                  style: const TextStyle(
                    color: Color(0xFF991B1B),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: () => history.loadHistory(page: 0),
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    if (history.operations.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.receipt_long_outlined,
                size: 56,
                color: Color(0xFF94A3B8),
              ),
              SizedBox(height: 12),
              Text(
                'Aún no tienes compras registradas',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Las compras y recargas en el catálogo aparecerán aquí ordenadas por fecha y hora.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: history.operations.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = history.operations[index];
        final dateStr = item.fechaCreacion != null
            ? _dateFormat.format(item.fechaCreacion!)
            : 'Fecha registrada';

        final isMobile = MediaQuery.of(context).size.width < 600;

        return Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _openOperationDetail(item),
            child: Padding(
              padding: EdgeInsets.all(isMobile ? 12 : 16),
              child: isMobile
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            ServicioLogoWidget(
                              idServicio: item.idServicio,
                              nombreServicio: item.nombreServicio,
                              fallbackLogoUrl: item.logoUrl,
                              size: 40,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${item.nombreProducto} • ${item.nombreServicio}',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.textPrimary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    dateStr,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppTheme.textSecondary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: item.isExitosa
                                    ? const Color(0xFFECFDF5)
                                    : const Color(0xFFFEF2F2),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                item.estado.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: item.isExitosa
                                      ? AppTheme.emeraldSuccess
                                      : AppTheme.crimsonError,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Ref: ${item.referencia}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textSecondary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    'Folio: ${item.folioProveedor ?? item.folio}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFF94A3B8),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${_currencyFormat.format(item.monto)} MXN',
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w900,
                                    color: AppTheme.royalBlue,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppTheme.royalBlue,
                                  size: 20,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        ServicioLogoWidget(
                          idServicio: item.idServicio,
                          nombreServicio: item.nombreServicio,
                          fallbackLogoUrl: item.logoUrl,
                          size: 50,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: item.isExitosa
                                          ? const Color(0xFFECFDF5)
                                          : const Color(0xFFFEF2F2),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      item.estado.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: item.isExitosa
                                            ? AppTheme.emeraldSuccess
                                            : AppTheme.crimsonError,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      dateStr,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textSecondary,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${item.nombreProducto} • ${item.nombreServicio}',
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Referencia: ${item.referencia}  |  Folio: ${item.folioProveedor ?? item.folio}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${_currencyFormat.format(item.monto)} MXN',
                              style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w900,
                                color: AppTheme.royalBlue,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextButton.icon(
                              onPressed: () => _openOperationDetail(item),
                              icon: const Icon(Icons.visibility_outlined, size: 16),
                              label: const Text('Ver Detalle'),
                            ),
                          ],
                        ),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}
