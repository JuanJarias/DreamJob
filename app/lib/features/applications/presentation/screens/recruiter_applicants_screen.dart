import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../core/utils/date_helpers.dart';
import '../../../../core/presentation/theme.dart';
import '../../../vacancies/domain/services/affinity_calculator.dart';
import '../../../vacancies/domain/entities/vacancy.dart';
import '../../../../core/utils/salary_formatter.dart';
import '../../../../core/presentation/widgets/common.dart';
import '../../domain/entities/application.dart';
import '../providers/applications_provider.dart';
import '../widgets/stage_badge_and_sheet.dart';

class RecruiterApplicantsScreen extends StatefulWidget {
  final Vacancy vacancy;

  const RecruiterApplicantsScreen({super.key, required this.vacancy});

  @override
  State<RecruiterApplicantsScreen> createState() =>
      _RecruiterApplicantsScreenState();
}

class _RecruiterApplicantsScreenState extends State<RecruiterApplicantsScreen> {
  bool _initialLoaded = false;
  bool _showEvaluated = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialLoaded) {
      _initialLoaded = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _refresh();
      });
    }
  }

  Future<void> _refresh() async {
    await context.read<ApplicationsProvider>().cargarPostulantesVacante(
          widget.vacancy,
        );
  }

  Future<void> _evaluate(
    VacancyApplicantRecord applicant, {
    required bool aprobado,
  }) async {
    final recruiterId = context.read<AuthProvider>().recruiter?.id;
    if (recruiterId == null) return;

    final provider = context.read<ApplicationsProvider>();
    final result = await provider.evaluarPostulante(
      vacante: widget.vacancy,
      applicant: applicant,
      aprobado: aprobado,
      reclutadorId: recruiterId,
    );

    if (!mounted) return;
    if (result == null) {
      if (provider.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(provider.error!),
            backgroundColor: DjColors.errorInk,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    if (aprobado) {
      await showMatchCelebrationDialog(
        context,
        vacante: widget.vacancy,
        candidate: applicant.candidate,
        matchId: result.matchId,
        postulacionId: result.postulacionId,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Descartaste a ${applicant.candidate.nombre}'),
          backgroundColor: DjColors.navy,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ApplicationsProvider>();
    final vacanteId = widget.vacancy.id ?? '';
    final pendientes = provider.pendientesParaVacante(vacanteId);
    final evaluados = provider.evaluadosParaVacante(vacanteId);
    final list = _showEvaluated ? evaluados : pendientes;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: FrostedTop(
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Center(child: CircleBack(onTap: () => Navigator.pop(context))),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Postulantes',
              style: TextStyle(
                color: DjColors.ink,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              widget.vacancy.titulo,
              style: const TextStyle(
                color: DjColors.muted,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('btn_refresh_applicants'),
            icon: const Icon(Icons.refresh, color: DjColors.ink, size: 20),
            tooltip: 'Actualizar postulantes',
            onPressed: provider.loading ? null : _refresh,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      key: const Key('tab_applicants_pending'),
                      label: Center(
                        child: Text('Pendientes (${pendientes.length})'),
                      ),
                      selected: !_showEvaluated,
                      onSelected: (_) => setState(() => _showEvaluated = false),
                      selectedColor: DjColors.navy,
                      backgroundColor: DjColors.wash,
                      labelStyle: TextStyle(
                        color: !_showEvaluated ? Colors.white : DjColors.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                          color: !_showEvaluated ? DjColors.navy : DjColors.line,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ChoiceChip(
                      key: const Key('tab_applicants_evaluated'),
                      label: Center(
                        child: Text('Evaluados (${evaluados.length})'),
                      ),
                      selected: _showEvaluated,
                      onSelected: (_) => setState(() => _showEvaluated = true),
                      selectedColor: DjColors.navy,
                      backgroundColor: DjColors.wash,
                      labelStyle: TextStyle(
                        color: _showEvaluated ? Colors.white : DjColors.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                          color: _showEvaluated ? DjColors.navy : DjColors.line,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: DjColors.navy,
                onRefresh: _refresh,
                child: _buildBody(provider, list, pendientes.length, evaluados.length),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    ApplicationsProvider provider,
    List<VacancyApplicantRecord> list,
    int pendingCount,
    int evaluatedCount,
  ) {
    if (provider.loading &&
        pendingCount == 0 &&
        evaluatedCount == 0) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(DjColors.navy),
        ),
      );
    }

    if (provider.error != null &&
        pendingCount == 0 &&
        evaluatedCount == 0) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 48),
          const Icon(
            Icons.cloud_off_outlined,
            size: 48,
            color: DjColors.errorInk,
          ),
          const SizedBox(height: 16),
          Text(
            provider.error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: DjColors.ink, fontSize: 15),
          ),
          const SizedBox(height: 20),
          Center(
            child: FilledButton.icon(
              onPressed: _refresh,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Reintentar'),
              style: FilledButton.styleFrom(
                backgroundColor: DjColors.navy,
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],
      );
    }

    if (list.isEmpty) {
      return ListView(
        key: Key(
          _showEvaluated
              ? 'empty_evaluated_applicants'
              : 'empty_pending_applicants',
        ),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 56),
        children: [
          Center(
            child: Container(
              width: 84,
              height: 84,
              decoration: const BoxDecoration(
                color: DjColors.wash,
                shape: BoxShape.circle,
              ),
              child: Icon(
                _showEvaluated
                    ? Icons.fact_check_outlined
                    : Icons.people_outline,
                size: 40,
                color: DjColors.navy,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            _showEvaluated
                ? 'Aún no has evaluado postulantes'
                : 'No hay perfiles pendientes por revisar',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: DjColors.ink,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _showEvaluated
                ? 'Cuando apruebes o descartes candidatos de esta vacante, aparecerán aquí para hacer seguimiento.'
                : 'Cuando nuevos candidatos deslicen a la derecha en esta oferta, aparecerán aquí listos para evaluar.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: DjColors.muted,
              fontSize: 14,
              height: 1.45,
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      key: const Key('recruiter_applicants_list'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
      itemCount: list.length,
      separatorBuilder: (context, index) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final applicant = list[index];
        return _ApplicantCard(
          applicant: applicant,
          vacancy: widget.vacancy,
          submitting: provider.submitting,
          onApprove: () => _evaluate(applicant, aprobado: true),
          onReject: () => _evaluate(applicant, aprobado: false),
          onUpdateStage: applicant.postulacionId == null
              ? null
              : () async {
                  final ok = await showApplicationStageSheet(
                    context,
                    postulacionId: applicant.postulacionId!,
                    currentStage: applicant.estado,
                    currentNote: applicant.notaEstado,
                    vacanteId: widget.vacancy.id,
                    subjectName:
                        '${applicant.candidate.nombre} · ${widget.vacancy.titulo}',
                  );
                  if (ok && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Etapa de postulación actualizada'),
                        backgroundColor: DjColors.navy,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
          onScheduleInterview: (applicant.matchActivo &&
                  applicant.matchId != null &&
                  applicant.estado != ApplicationStages.cerrada)
              ? () async {
                  final scheduled = await handleScheduleInterviewHook(
                    context,
                    matchId: applicant.matchId,
                    candidateName: applicant.candidate.nombre,
                    candidateEmail: applicant.candidate.email,
                    vacancyTitle: widget.vacancy.titulo,
                    vacanteId: widget.vacancy.id,
                    postulacionId: applicant.postulacionId,
                  );
                  if (scheduled && context.mounted) {
                    await _refresh();
                  }
                }
              : null,
        );
      },
    );
  }
}

class _ApplicantCard extends StatelessWidget {
  final VacancyApplicantRecord applicant;
  final Vacancy vacancy;
  final bool submitting;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback? onUpdateStage;
  final VoidCallback? onScheduleInterview;

  const _ApplicantCard({
    required this.applicant,
    required this.vacancy,
    required this.submitting,
    required this.onApprove,
    required this.onReject,
    this.onUpdateStage,
    this.onScheduleInterview,
  });

  String _initials(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final c = applicant.candidate;
    final age = calculateAge(c.fechaNacimiento);
    final affinity = calculateVacancyAffinity(
      vacante: vacancy,
      candidate: c,
    );
    final salaryLabel = c.salarioMinimo != null
        ? 'Desde \$ ${formatThousands(c.salarioMinimo!)} COP'
        : 'Salario sin especificar';
    final resumen = (c.resumenPerfil != null && c.resumenPerfil!.trim().isNotEmpty)
        ? c.resumenPerfil!.trim()
        : 'Sin resumen profesional registrado.';

    return DjCard(
      key: Key('applicant_card_${c.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: DjColors.navy,
                child: Text(
                  _initials(c.nombre),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.nombre,
                      style: const TextStyle(
                        color: DjColors.ink,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${c.ciudad} · $age años',
                      style: const TextStyle(
                        color: DjColors.muted,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (!applicant.isPendiente)
                ApplicationStagePill(estado: applicant.estado),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusPill(
                label: c.seniority ?? 'Nivel sin especificar',
                fg: DjColors.blue,
                bg: DjColors.tint,
              ),
              StatusPill(
                label: salaryLabel,
                fg: DjColors.ink,
                bg: DjColors.wash,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            resumen,
            style: const TextStyle(
              color: DjColors.ink,
              fontSize: 13,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          if (c.tecnologias.isNotEmpty) ...[
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: c.tecnologias.map((tech) {
                final isMatch = affinity.matchingTechIds.contains(tech.id);
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: isMatch ? DjColors.navy : DjColors.wash,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isMatch ? DjColors.navy : DjColors.line,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isMatch) ...[
                        const Icon(
                          Icons.check,
                          size: 12,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Text(
                        tech.nombre,
                        style: TextStyle(
                          color: isMatch ? Colors.white : DjColors.ink,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
          ] else
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text(
                'Sin tecnologías registradas en su perfil',
                style: TextStyle(color: DjColors.muted, fontSize: 12),
              ),
            ),
          if (!applicant.isPendiente &&
              applicant.notaEstado != null &&
              applicant.notaEstado!.isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: DjColors.wash,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: DjColors.line),
              ),
              child: Text(
                'Observación: ${applicant.notaEstado!}',
                style: const TextStyle(
                  color: DjColors.ink,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          const Divider(color: DjColors.line, height: 1),
          const SizedBox(height: 12),
          if (applicant.isPendiente)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: Key('btn_reject_applicant_${c.id}'),
                    onPressed: submitting ? null : onReject,
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text('Descartar'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: DjColors.errorInk,
                      side: const BorderSide(color: DjColors.errorLine),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    key: Key('btn_approve_applicant_${c.id}'),
                    onPressed: submitting ? null : onApprove,
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Aprobar'),
                    style: FilledButton.styleFrom(
                      backgroundColor: DjColors.navy,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            )
          else if (onUpdateStage != null || onScheduleInterview != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (onUpdateStage != null)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: Key('btn_update_stage_${c.id}'),
                      onPressed: submitting ? null : onUpdateStage,
                      icon: const Icon(Icons.edit_note_outlined, size: 18),
                      label: const Text('Actualizar etapa y observación'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: DjColors.navy,
                        side: const BorderSide(color: DjColors.line),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        textStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                if (onScheduleInterview != null) ...[
                  if (onUpdateStage != null) const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: Key('btn_schedule_applicant_${c.id}'),
                      onPressed: submitting ? null : onScheduleInterview,
                      icon: const Icon(Icons.event_available_outlined, size: 18),
                      label: const Text('Agendar entrevista'),
                      style: FilledButton.styleFrom(
                        backgroundColor: DjColors.navy,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        textStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}
