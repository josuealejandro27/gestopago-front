import 'package:flutter/foundation.dart';
import '../../core/error/exceptions.dart';
import '../../domain/entities/transaction_entity.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../../domain/usecases/commerce_usecases.dart';

/// Proveedor de estado reactivo para el Módulo 5: Historial de Compras Exitosas.
///
/// Cumple con todos los requerimientos del módulo:
/// - Consulta únicamente las operaciones exitosas asociadas al usuario autenticado (Anti-IDOR en servidor).
/// - Organización cronológica (de más reciente a más antigua).
/// - Paginación formal (`pagina`, `elementosPorPagina`, `totalPaginas`, `totalElementos`).
/// - Consulta del detalle completo de cada operación por su folio único (`POST /historial/detalle`).
class HistoryProvider extends ChangeNotifier {
  final TransactionRepository transactionRepository;
  late final GetSuccessfulHistoryUseCase _getHistoryUseCase;

  bool _isLoading = false;
  bool _isLoadingDetail = false;
  String? _errorMessage;

  List<HistorialItemEntity> _operations = [];
  HistorialItemEntity? _selectedOperationDetail;

  int _currentPage = 0;
  int _totalPages = 0;
  int _totalElements = 0;
  int _pageSize = 10;

  String? _filterNumeroCuenta;
  int? _filterIdServicio;
  bool _onlySuccessful = false;

  HistoryProvider({required this.transactionRepository}) {
    _getHistoryUseCase = GetSuccessfulHistoryUseCase(transactionRepository);
  }

  bool get isLoading => _isLoading;
  bool get isLoadingDetail => _isLoadingDetail;
  String? get errorMessage => _errorMessage;
  List<HistorialItemEntity> get operations => List.unmodifiable(_operations);
  HistorialItemEntity? get selectedOperationDetail => _selectedOperationDetail;

  int get currentPage => _currentPage;
  int get totalPages => _totalPages;
  int get totalElements => _totalElements;
  int get pageSize => _pageSize;
  String? get filterNumeroCuenta => _filterNumeroCuenta;
  int? get filterIdServicio => _filterIdServicio;
  bool get onlySuccessful => _onlySuccessful;

  bool get hasNextPage => _currentPage + 1 < _totalPages;
  bool get hasPreviousPage => _currentPage > 0;

  void setOnlySuccessful(bool value) {
    if (_onlySuccessful == value) return;
    _onlySuccessful = value;
    loadHistory(
      page: 0,
      numeroCuenta: _filterNumeroCuenta,
      idServicio: _filterIdServicio,
    );
  }

  /// Consulta la página indicada del historial de operaciones.
  Future<void> loadHistory({
    int page = 0,
    int? customPageSize,
    String? numeroCuenta,
    int? idServicio,
  }) async {
    if (_isLoading) return;
    _isLoading = true;
    _errorMessage = null;
    if (customPageSize != null) {
      _pageSize = customPageSize;
    }
    _filterNumeroCuenta = numeroCuenta;
    _filterIdServicio = idServicio;
    notifyListeners();

    try {
      final result = await _getHistoryUseCase.execute(
        pagina: page,
        elementosPorPagina: _pageSize,
        numeroCuenta: _filterNumeroCuenta,
        idServicio: _filterIdServicio,
        onlySuccessful: _onlySuccessful,
      );

      _operations = result.transacciones;
      _currentPage = result.paginaActual;
      _totalPages = result.totalPaginas;
      _totalElements = result.totalElementos;
      _isLoading = false;
      notifyListeners();
    } on AppException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'No fue posible consultar el historial de compras: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> nextPage() async {
    if (hasNextPage) {
      await loadHistory(
        page: _currentPage + 1,
        numeroCuenta: _filterNumeroCuenta,
        idServicio: _filterIdServicio,
      );
    }
  }

  Future<void> previousPage() async {
    if (hasPreviousPage) {
      await loadHistory(
        page: _currentPage - 1,
        numeroCuenta: _filterNumeroCuenta,
        idServicio: _filterIdServicio,
      );
    }
  }

  /// Consulta el detalle auditado de una operación específica en el servidor (`POST /historial/detalle`).
  Future<HistorialItemEntity?> loadOperationDetail(String folio) async {
    _isLoadingDetail = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final detail = await _getHistoryUseCase.getDetail(folio);
      _selectedOperationDetail = detail;
      _isLoadingDetail = false;
      notifyListeners();
      return detail;
    } on AppException catch (e) {
      _errorMessage = e.message;
      _isLoadingDetail = false;
      notifyListeners();
      return null;
    }
  }
}
