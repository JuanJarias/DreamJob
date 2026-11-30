import '../../../../core/error/guard.dart';
import '../../../../core/error/supabase_error_mapper.dart';
import '../datasources/swipes_remote_data_source.dart';
import '../../domain/entities/swipe.dart';
import '../../domain/repositories/swipes_repository.dart';

class SwipesRepositoryImpl implements SwipesRepository {
  SwipesRepositoryImpl(this._dataSource);

  final SwipesRemoteDataSource _dataSource;

  @override
  Future<List<SwipeRecord>> getCandidateSwipes(String userId) {
    return guardFailure(
      () => _dataSource.obtenerSwipesCandidato(userId),
      SupabaseErrorMapper.describe,
    );
  }

  @override
  Future<SwipeRecord> registerSwipe({
    required String userId,
    required String vacancyId,
    required String direction,
  }) {
    return guardFailure(
      () => _dataSource.registrarSwipe(
        usuarioId: userId,
        vacanteId: vacancyId,
        direccion: direction,
      ),
      SupabaseErrorMapper.describe,
    );
  }

  @override
  Future<void> deleteSwipe(String swipeId) {
    return guardFailure(
      () => _dataSource.eliminarSwipe(swipeId),
      SupabaseErrorMapper.describe,
    );
  }
}
