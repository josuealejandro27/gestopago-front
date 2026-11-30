import 'package:flutter/foundation.dart';
import '../../core/error/exceptions.dart';
import '../../domain/entities/product_entity.dart';
import '../../domain/repositories/catalog_repository.dart';
import '../../domain/usecases/commerce_usecases.dart';

/// Proveedor de estado reactivo para el Módulo 3: Catálogo de Productos GestoPago.
///
/// Gestiona:
/// - Consulta eficiente con caché en memoria (evitando peticiones HTTP repetitivas).
/// - Organización por categorías (`servicio`).
/// - Búsqueda reactiva por nombre, servicio o UPC y filtro de disponibilidad.
/// - Paginación del lado del cliente para renderizar 900+ productos sin bloquear la interfaz.
class CatalogProvider extends ChangeNotifier {
  final CatalogRepository catalogRepository;
  late final GetCatalogUseCase _getCatalogUseCase;

  static const int defaultPageSize = 24;

  bool _isLoading = false;
  String? _errorMessage;
  DateTime? _lastSyncDate;
  List<ProductEntity> _allProducts = [];
  List<ProductEntity> _filteredProducts = [];
  List<String> _serviceCategories = ['Todos'];

  String _searchQuery = '';
  String _selectedCategory = 'Todos';
  bool _onlyAvailable = false;
  int _currentPage = 0;

  int _selectedSection = 0; // 0: Recargas Telefónicas, 1: Pago de Servicios, 2: Todos
  String _selectedCarrier = 'Todos';
  double? _selectedAmount;

  final List<String> _carriers = [
    'Todos',
    'Telcel',
    'AT&T',
    'Movistar',
    'Unefon',
    'Bait',
    'Virgin Mobile',
  ];

  final List<double?> _rechargeAmounts = [
    null,
    10.0,
    20.0,
    30.0,
    50.0,
    100.0,
    150.0,
    200.0,
    300.0,
    500.0,
  ];

  CatalogProvider({required this.catalogRepository}) {
    _getCatalogUseCase = GetCatalogUseCase(catalogRepository);
  }

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  DateTime? get lastSyncDate => _lastSyncDate;
  List<ProductEntity> get allProducts => List.unmodifiable(_allProducts);
  List<ProductEntity> get filteredProducts =>
      List.unmodifiable(_filteredProducts);
  List<String> get serviceCategories => List.unmodifiable(_serviceCategories);

  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;
  bool get onlyAvailable => _onlyAvailable;
  int get currentPage => _currentPage;

  int get selectedSection => _selectedSection;
  String get selectedCarrier => _selectedCarrier;
  double? get selectedAmount => _selectedAmount;
  List<String> get carriers => List.unmodifiable(_carriers);
  List<double?> get rechargeAmounts => List.unmodifiable(_rechargeAmounts);

  int get recargasCount =>
      _allProducts.where((p) => p.isRecargaTelefonica).length;
  int get serviciosCount =>
      _allProducts.where((p) => !p.isRecargaTelefonica).length;

  int get totalPages {
    if (_filteredProducts.isEmpty) return 1;
    return (_filteredProducts.length / defaultPageSize).ceil();
  }

  /// Productos correspondientes a la página actual para mantener 60fps en Web y Móvil.
  List<ProductEntity> get paginatedProducts {
    if (_filteredProducts.isEmpty) return const [];
    final start = _currentPage * defaultPageSize;
    if (start >= _filteredProducts.length) return const [];
    final end = (start + defaultPageSize).clamp(0, _filteredProducts.length);
    return _filteredProducts.sublist(start, end);
  }

  /// Carga el catálogo desde la caché o desde el backend si `forceRefresh` es `true`.
  Future<void> loadCatalog({bool forceRefresh = false}) async {
    if (_isLoading) return;
    if (!forceRefresh && _allProducts.isNotEmpty) {
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final snapshot = await _getCatalogUseCase.execute(
        forceRefresh: forceRefresh,
      );
      _allProducts = snapshot.productos;
      _lastSyncDate = snapshot.fechaActualizacion ?? DateTime.now();

      final categoriesSet = <String>{};
      for (final p in _allProducts) {
        if (p.categoriaServicio.trim().isNotEmpty) {
          categoriesSet.add(p.categoriaServicio.trim());
        }
      }
      final sortedCategories = categoriesSet.toList()
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      _serviceCategories = ['Todos', ...sortedCategories];

      if (!_serviceCategories.contains(_selectedCategory)) {
        _selectedCategory = 'Todos';
      }

      _applyFilters();
      _isLoading = false;
      notifyListeners();
    } on AppException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error al consultar el catálogo de productos: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    _currentPage = 0;
    _applyFilters();
    notifyListeners();
  }

  void setSelectedCategory(String category) {
    if (_selectedCategory == category) return;
    _selectedCategory = category;
    _currentPage = 0;
    _applyFilters();
    notifyListeners();
  }

  void setOnlyAvailable(bool value) {
    if (_onlyAvailable == value) return;
    _onlyAvailable = value;
    _currentPage = 0;
    _applyFilters();
    notifyListeners();
  }

  void setSelectedSection(int section) {
    if (_selectedSection == section) return;
    _selectedSection = section;
    _currentPage = 0;
    _applyFilters();
    notifyListeners();
  }

  void setSelectedCarrier(String carrier) {
    if (_selectedCarrier == carrier) return;
    _selectedCarrier = carrier;
    _currentPage = 0;
    _applyFilters();
    notifyListeners();
  }

  void setSelectedAmount(double? amount) {
    if (_selectedAmount == amount) return;
    _selectedAmount = amount;
    _currentPage = 0;
    _applyFilters();
    notifyListeners();
  }

  void resetFilters() {
    _searchQuery = '';
    _selectedCategory = 'Todos';
    _selectedCarrier = 'Todos';
    _selectedAmount = null;
    _onlyAvailable = false;
    _currentPage = 0;
    _applyFilters();
    notifyListeners();
  }

  void nextPage() {
    if (_currentPage + 1 < totalPages) {
      _currentPage++;
      notifyListeners();
    }
  }

  void previousPage() {
    if (_currentPage > 0) {
      _currentPage--;
      notifyListeners();
    }
  }

  void goToPage(int page) {
    if (page >= 0 && page < totalPages) {
      _currentPage = page;
      notifyListeners();
    }
  }

  void _applyFilters() {
    bool? isRecarga;
    if (_selectedSection == 0) {
      isRecarga = true;
    } else if (_selectedSection == 1) {
      isRecarga = false;
    }

    _filteredProducts = _getCatalogUseCase.filterProducts(
      allProducts: _allProducts,
      searchQuery: _searchQuery,
      selectedService: _selectedSection == 1 ? _selectedCategory : null,
      onlyAvailable: _onlyAvailable,
      isRecarga: isRecarga,
      selectedCarrier: _selectedSection == 0 ? _selectedCarrier : null,
      selectedAmount: _selectedSection == 0 ? _selectedAmount : null,
    );
  }
}
