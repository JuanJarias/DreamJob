import 'package:flutter/material.dart';
import '../../../../core/presentation/theme.dart';
import '../../domain/entities/interview.dart';

/// How a status is shown: label, colors and icon.
class InterviewStatusMeta {
  final String code;
  final String label;
  final Color fg;
  final Color bg;
  final Color border;
  final IconData icon;

  const InterviewStatusMeta({
    required this.code,
    required this.label,
    required this.fg,
    required this.bg,
    required this.border,
    required this.icon,
  });
}

final Map<String, InterviewStatusMeta> _styles = {
  InterviewStatuses.programada: InterviewStatusMeta(
    code: InterviewStatuses.programada,
    label: 'Programada',
    fg: DjColors.navy,
    bg: DjColors.tint,
    border: DjColors.blue.withValues(alpha: 0.3),
    icon: Icons.event_available_outlined,
  ),
  InterviewStatuses.realizada: InterviewStatusMeta(
    code: InterviewStatuses.realizada,
    label: 'Realizada',
    fg: DjColors.green,
    bg: DjColors.greenBg,
    border: DjColors.green.withValues(alpha: 0.3),
    icon: Icons.check_circle_outline,
  ),
  InterviewStatuses.cancelada: const InterviewStatusMeta(
    code: InterviewStatuses.cancelada,
    label: 'Cancelada',
    fg: DjColors.errorInk,
    bg: DjColors.errorBg,
    border: DjColors.errorLine,
    icon: Icons.cancel_outlined,
  ),
};

InterviewStatusMeta interviewStatusMeta(String status) {
  return _styles[status] ?? _styles[InterviewStatuses.programada]!;
}
