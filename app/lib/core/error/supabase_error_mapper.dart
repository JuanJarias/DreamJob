import 'package:supabase_flutter/supabase_flutter.dart';

/// Turns Supabase and network errors into messages for the end user.
class SupabaseErrorMapper {
  const SupabaseErrorMapper._();

  static const String defaultMessage =
      'Ocurrió un error al procesar la vacante, intenta de nuevo';

  static String map(Object error, {String fallback = defaultMessage}) {
    return describe(error) ?? fallback;
  }

  /// Returns null when the error is not one of the known cases.
  static String? describe(Object error) {
    if (error is PostgrestException) {
      final msg = error.message.toLowerCase();
      if (msg.contains('salario_max') || msg.contains('salario')) {
        return 'El salario máximo no puede ser menor al salario mínimo';
      }
      if (msg.contains('modalidad')) {
        return 'Selecciona una modalidad válida';
      }
      if (msg.contains('seniority')) {
        return 'Selecciona un nivel de experiencia válido';
      }
      if (msg.contains('280 caracteres') || msg.contains('nota_estado')) {
        return 'La observación no puede superar los 280 caracteres';
      }
      if (msg.contains('500 caracteres')) {
        return 'El texto no puede superar los 500 caracteres';
      }
      if (msg.contains('posteriores al momento actual')) {
        return 'La fecha y hora de la entrevista deben ser posteriores al momento actual';
      }
      if (msg.contains('motivo de la cancelación') ||
          msg.contains('motivo_cancelacion')) {
        return 'Debes indicar el motivo de la cancelación';
      }
      if (msg.contains('enlace o dirección') ||
          msg.contains('detalle_acceso')) {
        return 'El enlace o dirección del encuentro es obligatorio';
      }
      if (msg.contains('match no existe') || msg.contains('no está activo')) {
        return 'Solo puedes agendar entrevistas desde un match activo';
      }
      if (msg.contains('no autorizado')) {
        return 'No tienes permisos para realizar esta acción';
      }
      if (msg.contains('not authenticated') || msg.contains('no autenticado')) {
        return 'Debes iniciar sesión para realizar esta acción';
      }
    }
    final str = error.toString().toLowerCase();
    if (str.contains('socketexception') ||
        str.contains('failed host lookup') ||
        str.contains('network') ||
        str.contains('timeout') ||
        str.contains('connection') ||
        str.contains('conexión') ||
        str.contains('conexion')) {
      return 'No hay conexión a internet. Revisa tu conexión e intenta de nuevo';
    }
    return null;
  }
}
