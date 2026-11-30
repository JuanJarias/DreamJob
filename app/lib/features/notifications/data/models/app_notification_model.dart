import '../../domain/entities/app_notification.dart';

/// Maps Supabase rows to [AppNotification].
abstract final class AppNotificationModel {
  static AppNotification fromMap(Map<String, dynamic> map) {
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
}
