class NotificationTypes {
  const NotificationTypes._();

  static const String newApplicant = 'nuevo_postulante';
  static const String newMatch = 'match_nuevo';
  static const String applicationStatus = 'estado_postulacion';
  static const String interviewScheduled = 'entrevista_agendada';
}

class AppNotification {
  final String id;
  final String userId;
  final String type;
  final String title;
  final String body;
  final String? vacancyId;
  final String? applicationId;
  final bool read;
  final DateTime? createdAt;

  const AppNotification({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.body,
    this.vacancyId,
    this.applicationId,
    this.read = false,
    this.createdAt,
  });

  factory AppNotification.fromMap(Map<String, dynamic> map) {
    return AppNotification(
      id: map['id'] as String,
      userId: map['usuario_id'] as String,
      type: map['tipo'] as String,
      title: map['titulo'] as String,
      body: map['cuerpo'] as String,
      vacancyId: map['vacante_id'] as String?,
      applicationId: map['postulacion_id'] as String?,
      read: map['leida'] as bool? ?? false,
      createdAt: map['created_at'] == null
          ? null
          : DateTime.tryParse(map['created_at'] as String),
    );
  }

  AppNotification markedAsRead() {
    return AppNotification(
      id: id,
      userId: userId,
      type: type,
      title: title,
      body: body,
      vacancyId: vacancyId,
      applicationId: applicationId,
      read: true,
      createdAt: createdAt,
    );
  }
}
