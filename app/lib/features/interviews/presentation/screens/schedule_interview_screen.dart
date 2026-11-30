import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../applications/presentation/providers/applications_provider.dart';
import '../../../auth/presentation/widgets/auth_error_banner.dart';
import '../../../auth/presentation/widgets/auth_primary_button.dart';
import '../../../auth/presentation/widgets/auth_text_field.dart';
import '../../../../core/utils/date_helpers.dart';
import '../../../../core/presentation/theme.dart';
import '../../../../core/presentation/widgets/common.dart';
import '../../domain/entities/interview.dart';
import '../providers/interviews_provider.dart';

class ScheduleInterviewArguments {
  final String matchId;
  final String? postulacionId;
  final String? vacanteId;
  final String candidateName;
  final String? candidateEmail;
  final String vacancyTitle;
  final InterviewRecord? existingInterview;

  const ScheduleInterviewArguments({
    required this.matchId,
    this.postulacionId,
    this.vacanteId,
    required this.candidateName,
    this.candidateEmail,
    required this.vacancyTitle,
    this.existingInterview,
  });
}

class ScheduleInterviewScreen extends StatefulWidget {
  final ScheduleInterviewArguments args;

  const ScheduleInterviewScreen({super.key, required this.args});

  @override
  State<ScheduleInterviewScreen> createState() =>
      _ScheduleInterviewScreenState();
}

class _ScheduleInterviewScreenState extends State<ScheduleInterviewScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _accessController;
  late final TextEditingController _notesController;

  late String _etapa;
  late String _modalidad;
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  String? _dateTimeError;

  bool get isRescheduling => widget.args.existingInterview != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.args.existingInterview;
    _etapa = existing?.etapa ?? InterviewStages.llamadaInicial;
    _modalidad = existing?.modalidad ?? InterviewModalities.virtual;
    _accessController = TextEditingController(
      text: existing?.detalleAcceso ?? '',
    );
    _notesController = TextEditingController(
      text: existing?.notasPreparacion ?? '',
    );
    if (existing != null) {
      final local = existing.fechaHora.toLocal();
      _selectedDate = DateTime(local.year, local.month, local.day);
      _selectedTime = TimeOfDay(hour: local.hour, minute: local.minute);
    }
  }

  @override
  void dispose() {
    _accessController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  T? _maybeProvider<T>(BuildContext context, {bool listen = false}) {
    try {
      return Provider.of<T>(context, listen: listen);
    } on ProviderNotFoundException {
      return null;
    }
  }

  DateTime? get _combinedDateTime {
    if (_selectedDate == null || _selectedTime == null) return null;
    return DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );
  }

  Future<void> _pickDate() async {
    final now = context.read<InterviewsProvider>().currentNow;
    final initial = _selectedDate ?? now.add(const Duration(days: 1));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 1),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = picked;
        _dateTimeError = null;
      });
    }
  }

  Future<void> _pickTime() async {
    final initial = _selectedTime ?? const TimeOfDay(hour: 10, minute: 0);
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedTime = picked;
        _dateTimeError = null;
      });
    }
  }

  String _formatTime(TimeOfDay time) {
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  Future<void> _handleSubmit() async {
    final provider = context.read<InterviewsProvider>();
    provider.clearError();

    final formValid = _formKey.currentState?.validate() ?? false;

    String? dtError;
    if (_selectedDate == null || _selectedTime == null) {
      dtError = 'Selecciona la fecha y hora de la entrevista';
    } else if (!_combinedDateTime!.isAfter(provider.currentNow)) {
      dtError = 'La fecha y hora deben ser posteriores al momento actual';
    }

    setState(() => _dateTimeError = dtError);

    if (!formValid || dtError != null) return;

    final fechaHora = _combinedDateTime!;
    final InterviewRecord? saved;

    if (isRescheduling) {
      saved = await provider.reprogramarEntrevista(
        entrevistaId: widget.args.existingInterview!.id,
        etapa: _etapa,
        fechaHora: fechaHora,
        modalidad: _modalidad,
        detalleAcceso: _accessController.text,
        notasPreparacion: _notesController.text,
      );
    } else {
      saved = await provider.programarEntrevista(
        matchId: widget.args.matchId,
        postulacionId: widget.args.postulacionId,
        etapa: _etapa,
        fechaHora: fechaHora,
        modalidad: _modalidad,
        detalleAcceso: _accessController.text,
        notasPreparacion: _notesController.text,
      );
    }

    if (!mounted) return;
    if (saved == null) return;

    if (!isRescheduling) {
      final apps = _maybeProvider<ApplicationsProvider>(context);
      apps?.marcarEnEntrevistaLocal(
        postulacionId: saved.postulacionId ?? widget.args.postulacionId,
        matchId: widget.args.matchId,
        vacanteId: saved.vacanteId.isNotEmpty
            ? saved.vacanteId
            : widget.args.vacanteId,
      );
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isRescheduling
              ? 'Entrevista reprogramada correctamente'
              : 'Entrevista agendada y postulación actualizada a En entrevista',
        ),
        backgroundColor: DjColors.navy,
        behavior: SnackBarBehavior.floating,
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<InterviewsProvider>();
    final submitting = provider.submitting;
    final isVirtual = _modalidad == InterviewModalities.virtual;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: FrostedTop(
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Center(
            child: CircleBack(
              onTap: submitting ? null : () => Navigator.of(context).pop(false),
            ),
          ),
        ),
        title: Text(
          isRescheduling ? 'Reprogramar entrevista' : 'Agendar entrevista',
          style: const TextStyle(
            color: DjColors.ink,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (provider.error != null) ...[
                  AuthErrorBanner(error: provider.error),
                  const SizedBox(height: 16),
                ],
                DjCard(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: DjColors.tint,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.event_available_outlined,
                          color: DjColors.navy,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.args.candidateName,
                              style: const TextStyle(
                                color: DjColors.ink,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.args.vacancyTitle,
                              style: const TextStyle(
                                color: DjColors.muted,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (widget.args.candidateEmail != null &&
                                widget.args.candidateEmail!.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                widget.args.candidateEmail!,
                                style: const TextStyle(
                                  color: DjColors.blue,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                DjCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Etapa de la entrevista',
                        style: TextStyle(
                          color: DjColors.ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: InterviewStages.values.map((stage) {
                          final selected = _etapa == stage;
                          return ChoiceChip(
                            key: Key('stage_chip_$stage'),
                            label: Text(stage),
                            selected: selected,
                            onSelected: submitting
                                ? null
                                : (_) => setState(() => _etapa = stage),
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
                      const SizedBox(height: 18),
                      const Text(
                        'Fecha y hora',
                        style: TextStyle(
                          color: DjColors.ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _PickerTile(
                              key: const Key('picker_interview_date'),
                              icon: Icons.calendar_today_outlined,
                              label: _selectedDate == null
                                  ? 'Seleccionar fecha'
                                  : formatShortDate(_selectedDate!),
                              isPlaceholder: _selectedDate == null,
                              onTap: submitting ? null : _pickDate,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _PickerTile(
                              key: const Key('picker_interview_time'),
                              icon: Icons.access_time_outlined,
                              label: _selectedTime == null
                                  ? 'Seleccionar hora'
                                  : _formatTime(_selectedTime!),
                              isPlaceholder: _selectedTime == null,
                              onTap: submitting ? null : _pickTime,
                            ),
                          ),
                        ],
                      ),
                      if (_dateTimeError != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _dateTimeError!,
                          key: const Key('error_interview_datetime'),
                          style: const TextStyle(
                            color: DjColors.errorInk,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      const Text(
                        'Modalidad del encuentro',
                        style: TextStyle(
                          color: DjColors.ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: InterviewModalities.values.map((mod) {
                          final selected = _modalidad == mod;
                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: mod == InterviewModalities.virtual ? 8 : 0,
                                left: mod == InterviewModalities.presencial ? 8 : 0,
                              ),
                              child: ChoiceChip(
                                key: Key('modality_chip_$mod'),
                                label: Center(child: Text(mod)),
                                selected: selected,
                                onSelected: submitting
                                    ? null
                                    : (_) => setState(() => _modalidad = mod),
                                selectedColor: DjColors.navy,
                                backgroundColor: DjColors.wash,
                                labelStyle: TextStyle(
                                  color: selected ? Colors.white : DjColors.ink,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                  side: BorderSide(
                                    color:
                                        selected ? DjColors.navy : DjColors.line,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 18),
                      AuthTextField(
                        key: const Key('field_interview_access'),
                        label: isVirtual
                            ? 'Enlace de la reunión'
                            : 'Dirección del encuentro',
                        hint: isVirtual
                            ? 'Ej. https://meet.google.com/abc-defg-hij'
                            : 'Ej. Calle 5 # 10-20, Oficina 301, Cali',
                        controller: _accessController,
                        prefixIcon: isVirtual
                            ? Icons.videocam_outlined
                            : Icons.location_on_outlined,
                        textInputAction: TextInputAction.next,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return isVirtual
                                ? 'Ingresa el enlace de la reunión virtual'
                                : 'Ingresa la dirección del encuentro presencial';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),
                      AuthTextField(
                        key: const Key('field_interview_notes'),
                        label: 'Notas de preparación (opcional)',
                        hint:
                            'Comparte temas clave, portafolio requerido o recomendaciones...',
                        controller: _notesController,
                        keyboardType: TextInputType.multiline,
                        maxLines: 3,
                        maxLength: 500,
                        textInputAction: TextInputAction.newline,
                        validator: (value) {
                          if (value != null && value.trim().length > 500) {
                            return 'Las notas de preparación no pueden superar los 500 caracteres';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                AuthPrimaryButton(
                  key: const Key('btn_submit_interview'),
                  label: isRescheduling
                      ? 'Guardar cambios'
                      : 'Agendar entrevista',
                  icon: isRescheduling
                      ? Icons.save_outlined
                      : Icons.event_available_outlined,
                  loading: submitting,
                  onPressed: _handleSubmit,
                ),
                const SizedBox(height: 10),
                Center(
                  child: TextButton(
                    onPressed: submitting
                        ? null
                        : () {
                            provider.clearError();
                            Navigator.of(context).pop(false);
                          },
                    child: const Text(
                      'Cancelar',
                      style: TextStyle(
                        color: DjColors.muted,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isPlaceholder;
  final VoidCallback? onTap;

  const _PickerTile({
    super.key,
    required this.icon,
    required this.label,
    required this.isPlaceholder,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        decoration: BoxDecoration(
          color: DjColors.wash,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: DjColors.line),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: isPlaceholder ? DjColors.muted : DjColors.navy),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: isPlaceholder ? DjColors.muted : DjColors.ink,
                  fontSize: 13,
                  fontWeight: isPlaceholder ? FontWeight.w500 : FontWeight.w700,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
