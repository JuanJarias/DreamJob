import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/di/injection_container.dart';
import '../../../auth/domain/entities/profiles.dart';
import '../../../interviews/presentation/screens/schedule_interview_screen.dart';
import '../../../interviews/presentation/providers/interviews_provider.dart';
import '../../../../core/presentation/theme.dart';
import '../../../vacancies/domain/entities/vacancy.dart';
import '../../../../core/presentation/widgets/common.dart';
import '../../domain/entities/application.dart';
import '../providers/applications_provider.dart';
import 'application_stage_style.dart';

/// Píldora visual estandarizada para la etapa de una postulación.
class ApplicationStagePill extends StatelessWidget {
  final String estado;

  const ApplicationStagePill({super.key, required this.estado});

  @override
  Widget build(BuildContext context) {
    final meta = applicationStageMeta(estado);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: meta.bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: meta.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(meta.icon, size: 13, color: meta.fg),
          const SizedBox(width: 5),
          Text(
            meta.label,
            style: TextStyle(
              color: meta.fg,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// Hoja modal para que el reclutador actualice etapa y nota informativa (HU-04).
Future<bool> showApplicationStageSheet(
  BuildContext context, {
  required String postulacionId,
  required String currentStage,
  String? currentNote,
  String? vacanteId,
  required String subjectName,
}) async {
  final initialStage =
      ApplicationStages.recruiterEditable.contains(currentStage)
          ? currentStage
          : ApplicationStages.matchConfirmado;

  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) {
      return _StageEditorSheetContent(
        postulacionId: postulacionId,
        initialStage: initialStage,
        initialNote: currentNote ?? '',
        vacanteId: vacanteId,
        subjectName: subjectName,
      );
    },
  );
  return saved == true;
}

class _StageEditorSheetContent extends StatefulWidget {
  final String postulacionId;
  final String initialStage;
  final String initialNote;
  final String? vacanteId;
  final String subjectName;

  const _StageEditorSheetContent({
    required this.postulacionId,
    required this.initialStage,
    required this.initialNote,
    this.vacanteId,
    required this.subjectName,
  });

  @override
  State<_StageEditorSheetContent> createState() =>
      _StageEditorSheetContentState();
}

class _StageEditorSheetContentState extends State<_StageEditorSheetContent> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _noteController;
  late String _selectedStage;
  String? _localError;

  @override
  void initState() {
    super.initState();
    _selectedStage = widget.initialStage;
    _noteController = TextEditingController(text: widget.initialNote);
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final provider = context.read<ApplicationsProvider>();
    final ok = await provider.actualizarEstado(
      postulacionId: widget.postulacionId,
      estado: _selectedStage,
      nota: _noteController.text,
      vacanteId: widget.vacanteId,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _localError =
            provider.error ?? 'No pudimos guardar el cambio de etapa';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final submitting = context.watch<ApplicationsProvider>().submitting;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: DjColors.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Actualizar etapa del proceso',
                style: TextStyle(
                  color: DjColors.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.subjectName,
                style: const TextStyle(
                  color: DjColors.muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Etapa actual',
                style: TextStyle(
                  color: DjColors.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ApplicationStages.recruiterEditable.map((stage) {
                  final meta = applicationStageMeta(stage);
                  final selected = _selectedStage == stage;
                  return ChoiceChip(
                    key: Key('stage_choice_$stage'),
                    label: Text(meta.label),
                    selected: selected,
                    onSelected: submitting
                        ? null
                        : (_) => setState(() => _selectedStage = stage),
                    selectedColor: DjColors.navy,
                    backgroundColor: DjColors.wash,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : DjColors.ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: selected ? DjColors.navy : DjColors.line,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              const Text(
                'Observación para el candidato (opcional)',
                style: TextStyle(
                  color: DjColors.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                key: const Key('field_stage_note'),
                controller: _noteController,
                maxLines: 3,
                maxLength: 280,
                enabled: !submitting,
                validator: (val) {
                  if (val != null && val.trim().length > 280) {
                    return 'La observación no puede superar los 280 caracteres';
                  }
                  return null;
                },
                decoration: InputDecoration(
                  hintText:
                      'Ej: Te escribiremos al correo para coordinar la entrevista o motivo del cierre.',
                  hintStyle: const TextStyle(color: DjColors.muted, fontSize: 13),
                  filled: true,
                  fillColor: DjColors.wash,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: DjColors.line),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: DjColors.line),
                  ),
                ),
              ),
              if (_localError != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: DjColors.errorBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: DjColors.errorLine),
                  ),
                  child: Text(
                    _localError!,
                    style: const TextStyle(
                      color: DjColors.errorInk,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: submitting
                          ? null
                          : () => Navigator.of(context).pop(false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: DjColors.ink,
                        side: const BorderSide(color: DjColors.line),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text(
                        'Cancelar',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      key: const Key('btn_save_stage_change'),
                      onPressed: submitting ? null : _save,
                      style: FilledButton.styleFrom(
                        backgroundColor: DjColors.navy,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text(
                        submitting ? 'Guardando...' : 'Guardar cambios',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Diálogo celebratorio cuando se concreta un match bidireccional (HU-02).
Future<void> showMatchCelebrationDialog(
  BuildContext context, {
  required Vacancy vacante,
  required CandidateProfile candidate,
  String? matchId,
  String? postulacionId,
}) async {
  final action = await showDialog<String>(
    context: context,
    builder: (dialogContext) {
      final empresaNombre = vacante.empresa?.nombre ?? 'Tu empresa';
      final empresaMono = vacante.empresa?.monograma ??
          (empresaNombre.isNotEmpty ? empresaNombre[0].toUpperCase() : 'E');
      final iniciales = _initialsFromName(candidate.nombre);

      return Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: DjColors.greenBg,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.handshake_outlined,
                  color: DjColors.green,
                  size: 32,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                '¡Es un Match!',
                key: Key('match_celebration_title'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: DjColors.ink,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Ya existe interés mutuo con ${candidate.nombre} para ${vacante.titulo}.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: DjColors.muted,
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: DjColors.wash,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: DjColors.line),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CompanyMark(
                          company: empresaNombre,
                          mono: empresaMono,
                          size: 40,
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10),
                          child: Icon(
                            Icons.sync_alt,
                            color: DjColors.green,
                            size: 20,
                          ),
                        ),
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: DjColors.navy,
                          child: Text(
                            iniciales,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.mail_outline,
                          size: 14,
                          color: DjColors.blue,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            candidate.email,
                            style: const TextStyle(
                              color: DjColors.ink,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              PrimaryPill(
                key: const Key('btn_match_schedule_interview'),
                label: 'Agendar entrevista',
                icon: Icons.event_available_outlined,
                onTap: () => Navigator.of(dialogContext).pop('schedule'),
              ),
              const SizedBox(height: 8),
              TextButton(
                key: const Key('btn_match_continue_reviewing'),
                onPressed: () => Navigator.of(dialogContext).pop('continue'),
                child: const Text(
                  'Continuar revisando perfiles',
                  style: TextStyle(
                    color: DjColors.blue,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );

  if (action == 'schedule' && context.mounted) {
    await handleScheduleInterviewHook(
      context,
      matchId: matchId,
      candidateName: candidate.nombre,
      candidateEmail: candidate.email,
      vacancyTitle: vacante.titulo,
      vacanteId: vacante.id,
      postulacionId: postulacionId,
    );
  }
}

/// Puente limpio hacia la historia de agenda de entrevistas (HU-S3-03 / #49).
Future<bool> handleScheduleInterviewHook(
  BuildContext context, {
  String? matchId,
  required String candidateName,
  String? candidateEmail,
  required String vacancyTitle,
  String? vacanteId,
  String? postulacionId,
}) async {
  if (matchId != null && matchId.isNotEmpty) {
    final args = ScheduleInterviewArguments(
      matchId: matchId,
      postulacionId: postulacionId,
      vacanteId: vacanteId,
      candidateName: candidateName,
      candidateEmail: candidateEmail,
      vacancyTitle: vacancyTitle,
    );

    InterviewsProvider? existingProvider;
    try {
      existingProvider = Provider.of<InterviewsProvider>(context, listen: false);
    } on ProviderNotFoundException {
      existingProvider = null;
    }

    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => existingProvider != null
            ? ScheduleInterviewScreen(args: args)
            : ChangeNotifierProvider<InterviewsProvider>(
                create: (_) => sl<InterviewsProvider>(),
                child: ScheduleInterviewScreen(args: args),
              ),
      ),
    );
    return result == true;
  }

  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text(
        'Agenda de entrevistas',
        style: TextStyle(
          color: DjColors.ink,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'El calendario completo de entrevistas se habilitará con la historia HU-S3-03 para $candidateName ($vacancyTitle).',
            style: const TextStyle(color: DjColors.muted, fontSize: 13, height: 1.45),
          ),
          if (candidateEmail != null && candidateEmail.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Correo de contacto: $candidateEmail',
              style: const TextStyle(
                color: DjColors.ink,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
      actions: [
        if (postulacionId != null)
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await showApplicationStageSheet(
                context,
                postulacionId: postulacionId,
                currentStage: ApplicationStages.enEntrevista,
                vacanteId: vacanteId,
                subjectName: '$candidateName · $vacancyTitle',
              );
            },
            child: const Text(
              'Pasar a En entrevista',
              style: TextStyle(
                color: DjColors.navy,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Entendido'),
        ),
      ],
    ),
  );
  return false;
}

String _initialsFromName(String name) {
  final parts =
      name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}
