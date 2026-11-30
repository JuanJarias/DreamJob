import '../repositories/applications_repository.dart';

class UpdateApplicationStatusUseCase {
  const UpdateApplicationStatusUseCase(this._repository);

  final ApplicationsRepository _repository;

  Future<void> call({
    required String applicationId,
    required String status,
    String? note,
  }) {
    return _repository.updateApplicationStatus(
      applicationId: applicationId,
      status: status,
      note: note,
    );
  }
}
