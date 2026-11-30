import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/product_entity.dart';
import '../../providers/auth_session_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/purchase_provider.dart';
import '../../widgets/servicio_logo_widget.dart';
import '../purchase/purchase_modal_sheet.dart';

/// Pantalla responsiva del Módulo 3: Catálogo de Productos GestoPago.
///
/// Características:
/// - Consulta el catálogo sincronizado desde el backend (`POST /catalogo/productos`).
/// - Evita solicitudes repetitivas mediante caché en memoria.
/// - Permite desplazamiento horizontal en categorías de servicio y desplazamiento vertical en la cuadrícula.
/// - Búsqueda instantánea por producto, servicio o código UPC.
/// - Paginación eficiente y vista detallada de cada producto.
class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _searchCtrl = TextEditingController();
  final _currencyFormat = NumberFormat.currency(locale: 'es_MX', symbol: '\$');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CatalogProvider>().loadCatalog();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openProductDetailModal(ProductEntity product) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            ServicioLogoWidget(
              idServicio: product.idServicio,
              nombreServicio: product.servicio,
              fallbackLogoUrl: product.logoUrl,
              size: 46,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.producto,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'Categoría / Servicio: ${product.servicio}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildDetailRow(
                  'Precio Oficial Verificado',
                  '${_currencyFormat.format(product.precio)} MXN',
                  isHighlight: true,
                ),
                _buildDetailRow(
                  'Estado de Disponibilidad',
                  product.isDisponible
                      ? 'DISPONIBLE PARA COMPRA'
                      : 'NO DISPONIBLE / INACTIVO',
                ),
                _buildDetailRow('ID de Producto', '#${product.idProducto}'),
                _buildDetailRow('ID de Servicio', '#${product.idServicio}'),
                _buildDetailRow(
                  'Tipo de Referencia Requerida',
                  '${product.etiquetaTipoReferencia} (código: "${product.tipoReferencia}")',
                ),
                if (product.upc != null && product.upc!.isNotEmpty)
                  _buildDetailRow('Código UPC', product.upc!),
                _buildDetailRow(
                  'Dígito Verificador',
                  product.hasDigitoVerificador ? 'Requerido' : 'No requerido',
                ),
                if (product.legend != null &&
                    product.legend!.trim().isNotEmpty) ...[
                  const Divider(height: 24),
                  const Text(
                    'Descripción e Instrucciones del Servicio (Legend):',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.cardBorder),
                    ),
                    child: Text(
                      product.legend!.trim(),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cerrar'),
          ),
          if (product.isDisponible)
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop();
                _openPurchaseSheet(product);
              },
              icon: const Icon(Icons.shopping_cart_checkout_rounded, size: 18),
              label: const Text('Comprar Ahora'),
            ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(
    String label,
    String value, {
    bool isHighlight = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            flex: 6,
            child: Text(
              value,
              style: TextStyle(
                fontSize: isHighlight ? 16 : 13.5,
                fontWeight: isHighlight ? FontWeight.w800 : FontWeight.w600,
                color: isHighlight
                    ? AppTheme.emeraldSuccess
                    : AppTheme.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openPurchaseSheet(ProductEntity product) {
    final auth = context.read<AuthSessionProvider>();
    final defaultAcc = auth.selectedCuenta?.numeroCuenta ??
        auth.clienteProfile?.numeroCuenta ??
        '';
    context.read<PurchaseProvider>().startNewPurchaseIntent(
          product: product,
          defaultNumeroCuenta: defaultAcc,
        );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const PurchaseModalSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogProvider>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Barra superior de búsqueda, filtros y actualización
        Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: AppTheme.cardBorder)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Catálogo Oficial GestoPago',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      Text(
                        catalog.lastSyncDate != null
                            ? '${catalog.filteredProducts.length} productos disponibles'
                            : 'Consulta de servicios, recargas y paquetes comerciales',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FilterChip(
                        label: const Text('Solo disponibles'),
                        selected: catalog.onlyAvailable,
                        onSelected: catalog.setOnlyAvailable,
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: catalog.isLoading
                            ? null
                            : () => catalog.loadCatalog(forceRefresh: true),
                        icon: const Icon(Icons.sync_rounded, size: 18),
                        label: const Text('Actualizar'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Selector de Apartado: Recargas Telefónicas vs Pago de Servicios
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    avatar: const Icon(Icons.phone_android_rounded, size: 16),
                    label: Text(
                      catalog.allProducts.isNotEmpty
                          ? 'Recargas Telefónicas (${catalog.recargasCount})'
                          : 'Recargas Telefónicas',
                    ),
                    selected: catalog.selectedSection == 0,
                    onSelected: (_) => catalog.setSelectedSection(0),
                  ),
                  ChoiceChip(
                    avatar: const Icon(Icons.receipt_long_rounded, size: 16),
                    label: Text(
                      catalog.allProducts.isNotEmpty
                          ? 'Pago de Servicios (${catalog.serviciosCount})'
                          : 'Pago de Servicios',
                    ),
                    selected: catalog.selectedSection == 1,
                    onSelected: (_) => catalog.setSelectedSection(1),
                  ),
                  ChoiceChip(
                    avatar: const Icon(Icons.apps_rounded, size: 16),
                    label: const Text('Todo el Catálogo'),
                    selected: catalog.selectedSection == 2,
                    onSelected: (_) => catalog.setSelectedSection(2),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              TextField(
                key: const Key('catalog_search_field'),
                controller: _searchCtrl,
                onChanged: catalog.setSearchQuery,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(100),
                ],
                decoration: InputDecoration(
                  hintText: catalog.selectedSection == 0
                      ? 'Buscar recarga por operador (Telcel, AT&T...) o monto...'
                      : 'Buscar servicio (CFE, Telmex, Naturgy, SACMEX...) o producto...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: catalog.searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () {
                            _searchCtrl.clear();
                            catalog.setSearchQuery('');
                          },
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 12),

              // Filtros específicos según el apartado seleccionado
              if (catalog.selectedSection == 0) ...[
                // Filtro 1: Operador Telefónico (Telcel, AT&T, Movistar...)
                Row(
                  children: [
                    const Text(
                      'Operador:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SizedBox(
                        height: 36,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: catalog.carriers.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 6),
                          itemBuilder: (context, index) {
                            final carrier = catalog.carriers[index];
                            final isSelected =
                                catalog.selectedCarrier == carrier;
                            return ChoiceChip(
                              label: Text(carrier),
                              selected: isSelected,
                              onSelected: (_) =>
                                  catalog.setSelectedCarrier(carrier),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Filtro 2: Monto de Recarga ($10, $20, $30, $50, $100...)
                Row(
                  children: [
                    const Text(
                      'Monto:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SizedBox(
                        height: 36,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: catalog.rechargeAmounts.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 6),
                          itemBuilder: (context, index) {
                            final amount = catalog.rechargeAmounts[index];
                            final label =
                                amount == null ? 'Cualquiera' : '\$${amount.toInt()}';
                            final isSelected = catalog.selectedAmount == amount;
                            return ChoiceChip(
                              label: Text(label),
                              selected: isSelected,
                              onSelected: (_) =>
                                  catalog.setSelectedAmount(amount),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                // Carrusel de categorías de servicios
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: catalog.serviceCategories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final category = catalog.serviceCategories[index];
                      final isSelected = catalog.selectedCategory == category;
                      return ChoiceChip(
                        label: Text(category),
                        selected: isSelected,
                        onSelected: (_) =>
                            catalog.setSelectedCategory(category),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),

        // Cuerpo principal: Estado de carga, error, vacío o cuadrícula responsiva
        Expanded(
          child: _buildCatalogBody(catalog),
        ),

        // Barra inferior de paginación
        if (!catalog.isLoading && catalog.filteredProducts.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppTheme.cardBorder)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Página ${catalog.currentPage + 1} de ${catalog.totalPages}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                  ),
                ),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: catalog.currentPage > 0
                          ? catalog.previousPage
                          : null,
                      icon: const Icon(Icons.chevron_left_rounded, size: 18),
                      label: const Text('Anterior'),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: catalog.currentPage + 1 < catalog.totalPages
                          ? catalog.nextPage
                          : null,
                      icon: const Icon(Icons.chevron_right_rounded, size: 18),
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

  Widget _buildCatalogBody(CatalogProvider catalog) {
    if (catalog.isLoading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text(
              'Sincronizando catálogo oficial de productos GestoPago...',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    if (catalog.errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.cloud_off_rounded,
                      color: AppTheme.crimsonError,
                      size: 48,
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Error de Comunicación con el Catálogo',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      catalog.errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton.icon(
                      onPressed: () => catalog.loadCatalog(forceRefresh: true),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Reintentar Consulta'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final products = catalog.paginatedProducts;
    if (products.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.inventory_2_outlined,
                size: 54,
                color: Color(0xFF94A3B8),
              ),
              const SizedBox(height: 12),
              const Text(
                'No se encontraron productos con los filtros seleccionados',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () {
                  _searchCtrl.clear();
                  catalog.resetFilters();
                },
                icon: const Icon(Icons.filter_alt_off_rounded),
                label: const Text('Limpiar filtros de búsqueda'),
              ),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        int crossAxisCount = 2; // Móvil por defecto (2 columnas)
        if (constraints.maxWidth >= 1500) {
          crossAxisCount = 6;
        } else if (constraints.maxWidth >= 1200) {
          crossAxisCount = 5;
        } else if (constraints.maxWidth >= 960) {
          crossAxisCount = 4;
        } else if (constraints.maxWidth >= 640) {
          crossAxisCount = 3;
        } else {
          crossAxisCount = 2;
        }

        return GridView.builder(
          padding: const EdgeInsets.all(20),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            mainAxisExtent: 225,
          ),
          itemCount: products.length,
          itemBuilder: (context, index) {
            final product = products[index];
            return _buildProductCard(product);
          },
        );
      },
    );
  }

  Widget _buildProductCard(ProductEntity product) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openProductDetailModal(product),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ServicioLogoWidget(
                    idServicio: product.idServicio,
                    nombreServicio: product.servicio,
                    fallbackLogoUrl: product.logoUrl,
                    size: 46,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            product.servicio,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.royalBlue,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          product.producto,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: product.isDisponible
                          ? const Color(0xFFECFDF5)
                          : const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      product.isDisponible ? 'Activo' : 'Inactivo',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: product.isDisponible
                            ? AppTheme.emeraldSuccess
                            : AppTheme.crimsonError,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                product.legend != null && product.legend!.trim().isNotEmpty
                    ? product.legend!.trim()
                    : 'Referencia requerida: ${product.etiquetaTipoReferencia}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
              const Spacer(),
              const Divider(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Precio Oficial',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        Text(
                          '${_currencyFormat.format(product.precio)} MXN',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.royalBlue,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Ver información detallada',
                        onPressed: () => _openProductDetailModal(product),
                        icon: const Icon(
                          Icons.info_outline_rounded,
                          color: AppTheme.textSecondary,
                          size: 20,
                        ),
                      ),
                      ElevatedButton(
                        key: Key('buy_product_${product.idProducto}'),
                        onPressed: product.isDisponible
                            ? () => _openPurchaseSheet(product)
                            : null,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        child: const Text('Comprar'),
                      ),
                    ],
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
