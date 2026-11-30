import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/widgets/auth_error_banner.dart';
import '../../../../core/utils/date_helpers.dart';
import '../../../../core/presentation/theme.dart';
import '../../../../core/presentation/widgets/common.dart';
import '../../domain/entities/career_agent.dart';
import '../providers/form_agent_provider.dart';

/// Read-only history of every action the agent performed for the candidate
/// (#53). Entries cannot be edited or deleted, even from the database.
class AtsLogScreen extends StatefulWidget {
  const AtsLogScreen({super.key});

  @override
  State<AtsLogScreen> createState() => _AtsLogScreenState();
}

class _AtsLogScreenState extends State<AtsLogScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final userId = context.read<AuthProvider>().candidate?.id;
      if (userId == null) return;
      context.read<FormAgentProvider>().loadLog(userId);
    });
  }

  String _summary(AtsLogEntry entry) {
    final detail = entry.detail;
    switch (entry.action) {
      case AtsLogActions.documentsTailored:
        return '${detail['vacante'] ?? 'Vacante'}: ATS ${detail['puntaje_inicial']} a ${detail['puntaje_final']}';
      case AtsLogActions.formFilled:
        return '${detail['preguntas']} preguntas (${detail['desde_banco']} de tus respuestas, ${detail['desde_agente']} del agente)';
      case AtsLogActions.answerCopied:
        return '${detail['pregunta'] ?? ''}';
      case AtsLogActions.formSubmitted:
        final answers = detail['respuestas'];
        final count = answers is List ? answers.length : 0;
        final url = detail['formulario_url'];
        return url == null
            ? '$count respuestas enviadas'
            : '$count respuestas enviadas en $url';
      default:
        return '';
    }
  }

  IconData _icon(String action) {
    switch (action) {
      case AtsLogActions.documentsTailored:
        return Icons.description_outlined;
      case AtsLogActions.formFilled:
        return Icons.auto_awesome;
      case AtsLogActions.answerCopied:
        return Icons.copy;
      case AtsLogActions.formSubmitted:
        return Icons.task_alt;
      default:
        return Icons.history;
    }
  }

  @override
  Widget build(BuildContext context) {
    final agent = context.watch<FormAgentProvider>();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: FrostedTop(
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Center(child: CircleBack(onTap: () => Navigator.pop(context))),
        ),
        title: const Text(
          'Bitácora ATS',
          style: TextStyle(
            color: DjColors.ink,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          children: [
            const SectionHead(
              title: 'Todo lo que hizo el agente',
              sub:
                  'Cada acción queda registrada y no se puede editar ni borrar, para que puedas auditar tus postulaciones.',
            ),
            const SizedBox(height: 20),
            if (agent.error != null) ...[
              AuthErrorBanner(error: agent.error),
              const SizedBox(height: 16),
            ],
            if (agent.loadingLog && agent.log.isEmpty)
              const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(DjColors.navy),
                ),
              )
            else if (agent.log.isEmpty)
              const DjCard(
                key: Key('ats_log_empty'),
                child: Text(
                  'Tu bitácora está vacía. Aquí verás los documentos adaptados y los formularios que diligencies con el agente.',
                  style: TextStyle(
                    color: DjColors.muted,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              )
            else
              ...agent.log.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: DjCard(
                    key: Key('ats_log_${entry.id}'),
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(_icon(entry.action), color: DjColors.navy),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AtsLogActions.label(entry.action),
                                style: const TextStyle(
                                  color: DjColors.ink,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _summary(entry),
                                style: const TextStyle(
                                  color: DjColors.ink,
                                  fontSize: 13,
                                ),
                              ),
                              if (entry.createdAt != null)
                                Text(
                                  formatShortDateTime(
                                    entry.createdAt!.toLocal(),
                                  ),
                                  style: const TextStyle(
                                    color: DjColors.muted,
                                    fontSize: 12,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
