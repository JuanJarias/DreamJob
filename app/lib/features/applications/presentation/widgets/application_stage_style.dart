import 'package:flutter/material.dart';
import '../../../../core/presentation/theme.dart';
import '../../domain/entities/application.dart';

/// How a status is shown: label, colors and icon.
class ApplicationStageMeta {
  final String code;
  final String label;
  final Color fg;
  final Color bg;
  final Color border;
  final IconData icon;

  const ApplicationStageMeta({
    required this.code,
    required this.label,
    required this.fg,
    required this.bg,
    required this.border,
    required this.icon,
  });
}

final Map<String, ApplicationStageMeta> _styles = {
  ApplicationStages.enRevision: ApplicationStageMeta(
    code: ApplicationStages.enRevision,
    label: 'En revisión',
    fg: DjColors.sky,
    bg: DjColors.tint,
    border: DjColors.skySoft,
    icon: Icons.hourglass_top_outlined,
  ),
  ApplicationStages.matchConfirmado: ApplicationStageMeta(
    code: ApplicationStages.matchConfirmado,
    label: 'Match confirmado',
    fg: DjColors.green,
    bg: DjColors.greenBg,
    border: DjColors.green.withValues(alpha: 0.3),
    icon: Icons.handshake_outlined,
  ),
  ApplicationStages.enEntrevista: ApplicationStageMeta(
    code: ApplicationStages.enEntrevista,
    label: 'En entrevista',
    fg: DjColors.navy,
    bg: DjColors.tint,
    border: DjColors.blue.withValues(alpha: 0.3),
    icon: Icons.event_available_outlined,
  ),
  ApplicationStages.cerrada: ApplicationStageMeta(
    code: ApplicationStages.cerrada,
    label: 'Proceso cerrado',
    fg: DjColors.muted,
    bg: DjColors.wash,
    border: DjColors.line,
    icon: Icons.check_circle_outline,
  ),
};

ApplicationStageMeta applicationStageMeta(String status) {
  return _styles[status] ?? _styles[ApplicationStages.enRevision]!;
}
