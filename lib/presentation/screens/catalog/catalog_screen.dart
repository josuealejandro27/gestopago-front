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
  final _mobileScrollController = ScrollController();
  final _currencyFormat = NumberFormat.currency(locale: 'es_MX', symbol: '\$');
  bool _showMobileFilters = false;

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
    _mobileScrollController.dispose();
    super.dispose();
  }

  void _scrollToTopOnMobile() {
    if (_mobileScrollController.hasClients) {
      _mobileScrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  int _activeFilterCount(CatalogProvider catalog) {
    if (catalog.selectedSection == 0) {
      var count = 0;
      if (catalog.selectedCarrier != 'Todos') count++;
      if (catalog.selectedAmount != null) count++;
      return count;
    }
    if (catalog.selectedSection == 1 && catalog.selectedCategory != 'Todos') {
      return 1;
    }
    return 0;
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
    final isMobile = MediaQuery.of(context).size.width < 640;

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => catalog.loadCatalog(forceRefresh: true),
              child: CustomScrollView(
                controller: _mobileScrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: _buildMobileScrollableHeader(catalog),
                  ),
                  ..._buildMobileCatalogSlivers(catalog),
                ],
              ),
            ),
          ),
          if (!catalog.isLoading && catalog.filteredProducts.isNotEmpty)
            _buildMobilePaginationBar(catalog),
        ],
      );
    }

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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Catálogo Oficial GestoPago',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        Text(
                          catalog.lastSyncDate != null
                              ? '${catalog.filteredProducts.length} productos disponibles'
                              : 'Consulta de servicios, recargas y paquetes comerciales',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: catalog.isLoading
                        ? null
                        : () => catalog.loadCatalog(forceRefresh: true),
                    icon: const Icon(Icons.sync_rounded, size: 16),
                    label: const Text('Actualizar'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Carrusel horizontal compacto de Secciones
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    ChoiceChip(
                      avatar: const Icon(Icons.phone_android_rounded, size: 16),
                      label: Text(
                        catalog.allProducts.isNotEmpty
                            ? 'Recargas (${catalog.recargasCount})'
                            : 'Recargas Telefónicas',
                      ),
                      selected: catalog.selectedSection == 0,
                      onSelected: (_) => catalog.setSelectedSection(0),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      avatar: const Icon(Icons.receipt_long_rounded, size: 16),
                      label: Text(
                        catalog.allProducts.isNotEmpty
                            ? 'Servicios (${catalog.serviciosCount})'
                            : 'Pago de Servicios',
                      ),
                      selected: catalog.selectedSection == 1,
                      onSelected: (_) => catalog.setSelectedSection(1),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      avatar: const Icon(Icons.apps_rounded, size: 16),
                      label: Text(
                        catalog.allProducts.isNotEmpty
                            ? 'Todo (${catalog.allProducts.length})'
                            : 'Todo el Catálogo',
                      ),
                      selected: catalog.selectedSection == 2,
                      onSelected: (_) => catalog.setSelectedSection(2),
                    ),
                  ],
                ),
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

  Widget _buildMobileChoiceChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    IconData? icon,
  }) {
    return ChoiceChip(
      avatar: icon != null
          ? Icon(
              icon,
              size: 14,
              color: selected ? Colors.white : AppTheme.royalBlue,
            )
          : null,
      label: Text(label),
      selected: selected,
      showCheckmark: icon == null,
      checkmarkColor: Colors.white,
      backgroundColor: const Color(0xFFF1F5F9),
      selectedColor: AppTheme.royalBlue,
      side: BorderSide(
        color: selected ? AppTheme.royalBlue : AppTheme.cardBorder,
      ),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        color: selected ? Colors.white : AppTheme.textPrimary,
      ),
      labelPadding: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      onSelected: (_) => onTap(),
    );
  }

  Widget _buildMobileScrollableHeader(CatalogProvider catalog) {
    final activeFilters = _activeFilterCount(catalog);
    final filtersHighlighted = _showMobileFilters || activeFilters > 0;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppTheme.cardBorder)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Catálogo Oficial GestoPago',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      catalog.lastSyncDate != null
                          ? '${catalog.filteredProducts.length} productos disponibles'
                          : 'Consulta de servicios y recargas',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: catalog.isLoading
                    ? null
                    : () => catalog.loadCatalog(forceRefresh: true),
                icon: const Icon(Icons.sync_rounded, size: 15),
                label: const Text('Actualizar'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  minimumSize: const Size(0, 30),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 34,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _buildMobileChoiceChip(
                  icon: Icons.phone_android_rounded,
                  label: catalog.allProducts.isNotEmpty
                      ? 'Recargas (${catalog.recargasCount})'
                      : 'Recargas',
                  selected: catalog.selectedSection == 0,
                  onTap: () => catalog.setSelectedSection(0),
                ),
                const SizedBox(width: 6),
                _buildMobileChoiceChip(
                  icon: Icons.receipt_long_rounded,
                  label: catalog.allProducts.isNotEmpty
                      ? 'Servicios (${catalog.serviciosCount})'
                      : 'Servicios',
                  selected: catalog.selectedSection == 1,
                  onTap: () => catalog.setSelectedSection(1),
                ),
                const SizedBox(width: 6),
                _buildMobileChoiceChip(
                  icon: Icons.apps_rounded,
                  label: catalog.allProducts.isNotEmpty
                      ? 'Todo (${catalog.allProducts.length})'
                      : 'Todo',
                  selected: catalog.selectedSection == 2,
                  onTap: () => catalog.setSelectedSection(2),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('catalog_search_field'),
                  controller: _searchCtrl,
                  onChanged: catalog.setSearchQuery,
                  style: const TextStyle(fontSize: 13),
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(100),
                  ],
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 9,
                    ),
                    hintText: catalog.selectedSection == 0
                        ? 'Buscar recarga, operador o monto...'
                        : 'Buscar servicio o producto...',
                    hintStyle: const TextStyle(fontSize: 13),
                    prefixIcon: const Icon(Icons.search_rounded, size: 19),
                    prefixIconConstraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    suffixIcon: catalog.searchQuery.isNotEmpty
                        ? IconButton(
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 32,
                              minHeight: 32,
                            ),
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              catalog.setSearchQuery('');
                            },
                          )
                        : null,
                  ),
                ),
              ),
              if (catalog.selectedSection != 2) ...[
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  key: const Key('mobile_catalog_filters_toggle'),
                  onPressed: () =>
                      setState(() => _showMobileFilters = !_showMobileFilters),
                  icon: Icon(
                    _showMobileFilters
                        ? Icons.expand_less_rounded
                        : Icons.tune_rounded,
                    size: 16,
                  ),
                  label: Text(
                    activeFilters > 0 ? 'Filtros ($activeFilters)' : 'Filtros',
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: filtersHighlighted
                        ? const Color(0xFFEFF6FF)
                        : Colors.white,
                    side: BorderSide(
                      color: filtersHighlighted
                          ? AppTheme.royalBlue
                          : AppTheme.cardBorder,
                      width: 1.2,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    minimumSize: const Size(0, 38),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: _buildMobileCollapsibleFilters(catalog, activeFilters),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileCollapsibleFilters(
    CatalogProvider catalog,
    int activeFilters,
  ) {
    if (_showMobileFilters && catalog.selectedSection == 0) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Row(
            children: [
              const Text(
                'Operador:',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 32,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: catalog.carriers.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 6),
                    itemBuilder: (context, index) {
                      final carrier = catalog.carriers[index];
                      return _buildMobileChoiceChip(
                        label: carrier,
                        selected: catalog.selectedCarrier == carrier,
                        onTap: () => catalog.setSelectedCarrier(carrier),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Text(
                'Monto:',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 32,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: catalog.rechargeAmounts.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 6),
                    itemBuilder: (context, index) {
                      final amount = catalog.rechargeAmounts[index];
                      final label =
                          amount == null ? 'Cualquiera' : '\$${amount.toInt()}';
                      return _buildMobileChoiceChip(
                        label: label,
                        selected: catalog.selectedAmount == amount,
                        onTap: () => catalog.setSelectedAmount(amount),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    }

    if (_showMobileFilters && catalog.selectedSection == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Row(
            children: [
              const Text(
                'Categoría:',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 32,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: catalog.serviceCategories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 6),
                    itemBuilder: (context, index) {
                      final category = catalog.serviceCategories[index];
                      return _buildMobileChoiceChip(
                        label: category,
                        selected: catalog.selectedCategory == category,
                        onTap: () => catalog.setSelectedCategory(category),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    }

    if (!_showMobileFilters && activeFilters > 0) {
      final chips = <Widget>[];
      if (catalog.selectedSection == 0) {
        if (catalog.selectedCarrier != 'Todos') {
          chips.add(
            _buildRemovableFilterBadge(
              label: catalog.selectedCarrier,
              onRemove: () => catalog.setSelectedCarrier('Todos'),
            ),
          );
        }
        if (catalog.selectedAmount != null) {
          chips.add(
            _buildRemovableFilterBadge(
              label: '\$${catalog.selectedAmount!.toInt()}',
              onRemove: () => catalog.setSelectedAmount(null),
            ),
          );
        }
      } else if (catalog.selectedSection == 1 &&
          catalog.selectedCategory != 'Todos') {
        chips.add(
          _buildRemovableFilterBadge(
            label: catalog.selectedCategory,
            onRemove: () => catalog.setSelectedCategory('Todos'),
          ),
        );
      }

      if (chips.isNotEmpty) {
        return Padding(
          padding: const EdgeInsets.only(top: 6),
          child: SizedBox(
            height: 28,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                ...chips.expand((chip) => [chip, const SizedBox(width: 6)]),
                TextButton(
                  onPressed: () {
                    _searchCtrl.clear();
                    catalog.resetFilters();
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: const Size(0, 26),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    textStyle: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text('Limpiar'),
                ),
              ],
            ),
          ),
        );
      }
    }

    return const SizedBox.shrink();
  }

  Widget _buildRemovableFilterBadge({
    required String label,
    required VoidCallback onRemove,
  }) {
    return InputChip(
      label: Text(label),
      onDeleted: onRemove,
      deleteIcon: const Icon(Icons.close_rounded, size: 14, color: Colors.white),
      backgroundColor: AppTheme.royalBlue,
      side: const BorderSide(color: AppTheme.royalBlue),
      labelStyle: const TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
      labelPadding: const EdgeInsets.only(left: 6, right: 2),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }

  Widget _buildMobilePaginationBar(CatalogProvider catalog) {
    final canGoPrev = catalog.currentPage > 0;
    final canGoNext = catalog.currentPage + 1 < catalog.totalPages;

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
              'Página ${catalog.currentPage + 1} de ${catalog.totalPages}',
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
                onPressed: canGoPrev
                    ? () {
                        catalog.previousPage();
                        _scrollToTopOnMobile();
                      }
                    : null,
                icon: const Icon(Icons.chevron_left_rounded, size: 15),
                label: const Text('Anterior'),
                style: compactPageButtonStyle(canGoPrev),
              ),
              const SizedBox(width: 6),
              OutlinedButton.icon(
                onPressed: canGoNext
                    ? () {
                        catalog.nextPage();
                        _scrollToTopOnMobile();
                      }
                    : null,
                icon: const Icon(Icons.chevron_right_rounded, size: 15),
                iconAlignment: IconAlignment.end,
                label: const Text('Siguiente'),
                style: compactPageButtonStyle(canGoNext),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _buildMobileCatalogSlivers(CatalogProvider catalog) {
    if (catalog.isLoading) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: _buildLoadingState(),
        ),
      ];
    }

    if (catalog.errorMessage != null) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: _buildErrorState(catalog),
        ),
      ];
    }

    final products = catalog.paginatedProducts;
    if (products.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: _buildEmptyState(catalog),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        sliver: SliverList.separated(
          itemCount: products.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) => _buildProductCard(
            products[index],
            isCompact: true,
          ),
        ),
      ),
    ];
  }

  Widget _buildLoadingState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text(
              'Sincronizando catálogo oficial de productos GestoPago...',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(CatalogProvider catalog) {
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

  Widget _buildEmptyState(CatalogProvider catalog) {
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
              textAlign: TextAlign.center,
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

  Widget _buildCatalogBody(CatalogProvider catalog) {
    if (catalog.isLoading) {
      return _buildLoadingState();
    }

    if (catalog.errorMessage != null) {
      return _buildErrorState(catalog);
    }

    final products = catalog.paginatedProducts;
    if (products.isEmpty) {
      return _buildEmptyState(catalog);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        int crossAxisCount = 1;
        double extent = 150;
        if (constraints.maxWidth >= 1500) {
          crossAxisCount = 5;
          extent = 210;
        } else if (constraints.maxWidth >= 1200) {
          crossAxisCount = 4;
          extent = 210;
        } else if (constraints.maxWidth >= 960) {
          crossAxisCount = 3;
          extent = 210;
        } else if (constraints.maxWidth >= 640) {
          crossAxisCount = 2;
          extent = 190;
        } else {
          crossAxisCount = 1;
          extent = 148;
        }

        return GridView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: extent,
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

  Widget _buildProductCard(ProductEntity product, {bool isCompact = false}) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openProductDetailModal(product),
        child: Padding(
          padding: isCompact
              ? const EdgeInsets.symmetric(horizontal: 12, vertical: 10)
              : const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ServicioLogoWidget(
                    idServicio: product.idServicio,
                    nombreServicio: product.servicio,
                    fallbackLogoUrl: product.logoUrl,
                    size: isCompact ? 38 : 42,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.servicio,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.royalBlue,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          product.producto,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: isCompact ? 13.5 : 14,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: product.isDisponible
                          ? const Color(0xFFECFDF5)
                          : const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      product.isDisponible ? 'Activo' : 'Inactivo',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: product.isDisponible
                            ? AppTheme.emeraldSuccess
                            : AppTheme.crimsonError,
                      ),
                    ),
                  ),
                ],
              ),
              Divider(height: isCompact ? 10 : 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Precio',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        Text(
                          product.precio > 0
                              ? '${_currencyFormat.format(product.precio)} MXN'
                              : 'Monto Variable',
                          style: TextStyle(
                            fontSize: isCompact ? 14 : 14.5,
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
                          padding: isCompact
                              ? const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                )
                              : const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                          minimumSize: isCompact ? const Size(0, 34) : null,
                          tapTargetSize: isCompact
                              ? MaterialTapTargetSize.shrinkWrap
                              : null,
                          textStyle: isCompact
                              ? const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                )
                              : null,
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
