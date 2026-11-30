import 'package:flutter/foundation.dart';
import '../../domain/entities/vacancy.dart';
import '../../../../core/error/failure.dart';
import '../../domain/usecases/get_technology_catalog_usecase.dart';
import '../../domain/usecases/get_company_vacancies_usecase.dart';
import '../../domain/usecases/create_vacancy_usecase.dart';
import '../../domain/usecases/update_vacancy_usecase.dart';
import '../../domain/usecases/change_vacancy_status_usecase.dart';

class VacanciesProvider extends ChangeNotifier {
  VacanciesProvider({
    required this._getTechnologyCatalog,
    required this._getCompanyVacancies,
    required this._createVacancy,
    required this._updateVacancy,
    required this._changeVacancyStatus,
  });

  final GetTechnologyCatalogUseCase _getTechnologyCatalog;
  final GetCompanyVacanciesUseCase _getCompanyVacancies;
  final CreateVacancyUseCase _createVacancy;
  final UpdateVacancyUseCase _updateVacancy;
  final ChangeVacancyStatusUseCase _changeVacancyStatus;

  bool _loading = false;
  String? _error;
  List<Technology> _catalogoTecnologias = [];
  List<Vacancy> _vacantesEmpresa = [];

  bool get loading => _loading;
  String? get error => _error;
  List<Technology> get catalogoTecnologias => _catalogoTecnologias;
  List<Vacancy> get vacantesEmpresa => _vacantesEmpresa;

  void clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }

  Future<void> cargarCatalogoTecnologias({bool forceRefresh = false}) async {
    if (_catalogoTecnologias.isNotEmpty && !forceRefresh) return;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      _catalogoTecnologias = await _getTechnologyCatalog();
      _loading = false;
      _error = null;
    } catch (e) {
      _loading = false;
      _error = failureMessage(
        e,
        fallback: 'Ocurrió un error al procesar la vacante, intenta de nuevo',
      );
    }
    notifyListeners();
  }

  Future<void> cargarVacantesEmpresa(String empresaId) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      _vacantesEmpresa = await _getCompanyVacancies(empresaId);
      _loading = false;
      _error = null;
    } catch (e) {
      _loading = false;
      _error = failureMessage(
        e,
        fallback: 'Ocurrió un error al procesar la vacante, intenta de nuevo',
      );
    }
    notifyListeners();
  }

  Future<Vacancy?> guardarVacante({
    required Vacancy vacante,
    required List<String> tecnologiaIds,
  }) async {
    final trimmedTitulo = vacante.titulo.trim();
    final trimmedUbicacion = vacante.ubicacion.trim();
    final trimmedDescripcion = vacante.descripcion.trim();

    if (trimmedTitulo.isEmpty ||
        trimmedUbicacion.isEmpty ||
        trimmedDescripcion.isEmpty) {
      _error = 'Completa todos los campos obligatorios';
      notifyListeners();
      return null;
    }

    if (tecnologiaIds.isEmpty) {
      _error = 'Debes seleccionar al menos una tecnología';
      notifyListeners();
      return null;
    }

    if (vacante.salarioMin != null &&
        vacante.salarioMax != null &&
        vacante.salarioMax! < vacante.salarioMin!) {
      _error = 'El salario máximo no puede ser menor al salario mínimo';
      notifyListeners();
      return null;
    }

    _loading = true;
    _error = null;
    notifyListeners();

    final vacanteSanitizada = vacante.copyWith(
      titulo: trimmedTitulo,
      ubicacion: trimmedUbicacion,
      descripcion: trimmedDescripcion,
    );

    try {
      final Vacancy resultado;
      if (vacante.id == null || vacante.id!.isEmpty) {
        resultado = await _createVacancy(
          vacancy: vacanteSanitizada,
          technologyIds: tecnologiaIds,
        );
        _vacantesEmpresa = [resultado, ..._vacantesEmpresa];
      } else {
        resultado = await _updateVacancy(
          vacancy: vacanteSanitizada,
          technologyIds: tecnologiaIds,
        );
        _vacantesEmpresa = _vacantesEmpresa
            .map((v) => v.id == resultado.id ? resultado : v)
            .toList();
      }

      _loading = false;
      _error = null;
      notifyListeners();
      return resultado;
    } catch (e) {
      _loading = false;
      _error = failureMessage(
        e,
        fallback: 'Ocurrió un error al procesar la vacante, intenta de nuevo',
      );
      notifyListeners();
      return null;
    }
  }

  Future<bool> cambiarEstadoVacante({
    required String vacanteId,
    required String nuevoEstado,
  }) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final updated = await _changeVacancyStatus(
        vacancyId: vacanteId,
        newStatus: nuevoEstado,
      );
      _vacantesEmpresa = _vacantesEmpresa
          .map((v) => v.id == vacanteId ? updated : v)
          .toList();
      _loading = false;
      _error = null;
      notifyListeners();
      return true;
    } catch (e) {
      _loading = false;
      _error = failureMessage(
        e,
        fallback: 'Ocurrió un error al procesar la vacante, intenta de nuevo',
      );
      notifyListeners();
      return false;
    }
  }
}
