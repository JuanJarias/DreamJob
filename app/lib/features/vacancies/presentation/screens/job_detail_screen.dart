import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../applications/domain/entities/application.dart';
import '../../../applications/presentation/widgets/stage_badge_and_sheet.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../core/utils/date_helpers.dart';
import '../../../deck_filters/presentation/providers/deck_filters_provider.dart';
import '../../../swipes/domain/entities/swipe.dart';
import '../../../swipes/presentation/providers/swipes_provider.dart';
import '../../../../core/presentation/theme.dart';
import '../../../../core/presentation/widgets/common.dart';
import '../../domain/services/affinity_calculator.dart';
import '../../domain/entities/vacancy.dart';
import '../../../../core/utils/salary_formatter.dart';

class JobDetailArguments {
  final Vacancy vacancy;
  final bool showActions;
  final CandidateApplicationRecord? application;

  const JobDetailArguments({
    required this.vacancy,
    this.showActions = true,
    this.application,
  });
}

class JobDetailScreen extends StatelessWidget {
  final Vacancy vacancy;
  final bool showActions;
  final CandidateApplicationRecord? application;

  const JobDetailScreen({
    super.key,
    required this.vacancy,
    this.showActions = true,
    this.application,
  });

  Future<void> _registrarDecision(
    BuildContext context,
    String direccion,
  ) async {
    final auth = context.read<AuthProvider>();
    final swipes = context.read<SwipesProvider>();
    final userId = auth.candidate?.id;
    if (userId == null) return;

    final ok = await swipes.registrarSwipe(
      usuarioId: userId,
      vacante: vacancy,
      direccion: direccion,
    );

    if (!context.mounted) return;
    if (ok) {
      Navigator.pop(context, direccion);
    } else if (swipes.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(swipes.error!),
          backgroundColor: DjColors.errorInk,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _blockCompany(BuildContext context) async {
    final company = vacancy.empresa;
    final candidate = context.read<AuthProvider>().candidate;
    final filters = context.read<DeckFiltersProvider?>();
    if (company == null || candidate == null || filters == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('¿Bloquear a ${company.nombre}?'),
        content: const Text(
          'No volverás a ver vacantes de esta empresa en tu mazo. '
          'Puedes desbloquearla cuando quieras desde Filtros del mazo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            key: const Key('btn_confirm_block_company'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Bloquear',
              style: TextStyle(color: DjColors.errorInk),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final ok = await filters.blockCompany(
      userId: candidate.id,
      company: company,
    );
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (!ok) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(filters.error ?? 'No pudimos bloquear la empresa'),
          backgroundColor: DjColors.errorInk,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    context.read<SwipesProvider>().excludeCompany(company.id);
    messenger.showSnackBar(
      SnackBar(
        content: Text('Bloqueaste a ${company.nombre}'),
        backgroundColor: DjColors.navy,
        behavior: SnackBarBehavior.floating,
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final candidate = context.watch<AuthProvider>().candidate;
    final canBlockCompany = showActions &&
        candidate != null &&
        vacancy.empresa != null &&
        context.read<DeckFiltersProvider?>() != null;
    final swipes = context.watch<SwipesProvider>();
    final affinity = calculateVacancyAffinity(
      vacante: vacancy,
      candidate: candidate,
    );

    final empresaNombre = vacancy.empresa?.nombre ?? 'Empresa verificada';
    final empresaMono = vacancy.empresa?.monograma ??
        (empresaNombre.isNotEmpty ? empresaNombre[0].toUpperCase() : 'E');
    final empresaDesc = vacancy.empresa?.descripcion ?? '';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: FrostedTop(
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Center(child: CircleBack(onTap: () => Navigator.pop(context))),
        ),
        title: const Text(
          'Detalle de la vacante',
          style: TextStyle(
            color: DjColors.ink,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          if (canBlockCompany)
            IconButton(
              key: const Key('btn_detail_block_company'),
              icon: const Icon(
                Icons.block,
                color: DjColors.errorInk,
                size: 20,
              ),
              tooltip: 'Bloquear empresa',
              onPressed: () => _blockCompany(context),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DjCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CompanyMark(
                          company: empresaNombre,
                          mono: empresaMono,
                          size: 52,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                empresaNombre,
                                style: const TextStyle(
                                  color: DjColors.muted,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                vacancy.titulo,
                                style: const TextStyle(
                                  color: DjColors.ink,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (empresaDesc.trim().isNotEmpty) ...[
                      const SizedBox(height: 14),
                      const Divider(color: DjColors.line, height: 1),
                      const SizedBox(height: 12),
                      Text(
                        empresaDesc,
                        style: const TextStyle(
                          color: DjColors.muted,
                          fontSize: 13,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (application != null) ...[
                _ApplicationTimelineCard(application: application!),
                const SizedBox(height: 16),
              ],
              DjCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        StatusPill(
                          label: vacancy.modalidad,
                          fg: DjColors.blue,
                          bg: DjColors.tint,
                        ),
                        StatusPill(
                          label: vacancy.seniority,
                          fg: DjColors.ink,
                          bg: DjColors.wash,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _DetailInfoRow(
                      icon: Icons.location_on_outlined,
                      label: 'Ubicación',
                      value: vacancy.ubicacion,
                    ),
                    const SizedBox(height: 12),
                    _DetailInfoRow(
                      icon: Icons.payments_outlined,
                      label: 'Compensación',
                      value: formatVacancySalary(
                        vacancy.salarioMin,
                        vacancy.salarioMax,
                        vacancy.moneda,
                      ),
                    ),
                  ],
                ),
              ),
              if (affinity.razones.isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: DjColors.greenBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: DjColors.green.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.auto_awesome,
                            size: 18,
                            color: DjColors.green,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Afinidad con tu perfil',
                            style: TextStyle(
                              color: DjColors.green,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ...affinity.razones.map(
                        (razon) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '• $razon',
                            style: const TextStyle(
                              color: DjColors.ink,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              DjCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tecnologías requeridas',
                      style: TextStyle(
                        color: DjColors.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (vacancy.tecnologias.isEmpty)
                      const Text(
                        'Sin tecnologías especificadas',
                        style: TextStyle(color: DjColors.muted, fontSize: 13),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: vacancy.tecnologias.map((tech) {
                          final isMatch =
                              affinity.matchingTechIds.contains(tech.id);
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: isMatch ? DjColors.navy : DjColors.wash,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isMatch ? DjColors.navy : DjColors.line,
                              ),
                            ),
                            child: Text(
                              tech.nombre,
                              style: TextStyle(
                                color: isMatch ? Colors.white : DjColors.ink,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              DjCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Descripción del puesto',
                      style: TextStyle(
                        color: DjColors.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      vacancy.descripcion,
                      style: const TextStyle(
                        color: DjColors.ink,
                        fontSize: 14,
                        height: 1.55,
                      ),
                    ),
                  ],
                ),
              ),
              if (candidate != null) ...[
                const SizedBox(height: 16),
                _CareerAgentCard(vacancy: vacancy),
              ],
            ],
          ),
        ),
      ),
      bottomNavigationBar: showActions
          ? Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: DjColors.line)),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: OutlinedButton.icon(
                          key: const Key('btn_detail_skip'),
                          onPressed: swipes.submitting
                              ? null
                              : () => _registrarDecision(
                                    context,
                                    SwipeDirections.izquierda,
                                  ),
                          icon: const Icon(Icons.close, size: 18),
                          label: const Text('Omitir'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: DjColors.errorInk,
                            side: const BorderSide(color: DjColors.errorLine),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(25),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: FilledButton.icon(
                          key: const Key('btn_detail_apply'),
                          onPressed: swipes.submitting
                              ? null
                              : () => _registrarDecision(
                                    context,
                                    SwipeDirections.derecha,
                                  ),
                          icon: const Icon(Icons.check, size: 18),
                          label: const Text('Postular'),
                          style: FilledButton.styleFrom(
                            backgroundColor: DjColors.navy,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(25),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}

class _CareerAgentCard extends StatelessWidget {
  final Vacancy vacancy;

  const _CareerAgentCard({required this.vacancy});

  @override
  Widget build(BuildContext context) {
    return DjCard(
      key: const Key('career_agent_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_awesome, color: DjColors.navy, size: 20),
              SizedBox(width: 8),
              Text(
                'Agente de carrera',
                style: TextStyle(
                  color: DjColors.ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Prepara tus documentos y el formulario de la empresa con ayuda de IA.',
            style: TextStyle(color: DjColors.muted, fontSize: 13),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const Key('btn_agent_tailor'),
            onPressed: () => Navigator.pushNamed(
              context,
              '/agent/documents',
              arguments: vacancy,
            ),
            icon: const Icon(Icons.description_outlined, size: 18),
            label: const Text('Adaptar CV y carta'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('btn_agent_form'),
            onPressed: () => Navigator.pushNamed(
              context,
              '/agent/form',
              arguments: vacancy,
            ),
            icon: const Icon(Icons.assignment_outlined, size: 18),
            label: const Text('Diligenciar formulario externo'),
          ),
        ],
      ),
    );
  }
}

class _DetailInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: DjColors.sky),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: DjColors.muted,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                color: DjColors.ink,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ApplicationTimelineCard extends StatelessWidget {
  final CandidateApplicationRecord application;

  const _ApplicationTimelineCard({required this.application});

  @override
  Widget build(BuildContext context) {
    final steps = _buildSteps();
    return DjCard(
      key: const Key('application_timeline_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Seguimiento de postulación',
                style: TextStyle(
                  color: DjColors.ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              ApplicationStagePill(estado: application.estado),
            ],
          ),
          if (application.recruiterEmail != null &&
              application.recruiterEmail!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: DjColors.greenBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.mail_outline,
                    size: 16,
                    color: DjColors.green,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Contacto de la empresa: ${application.recruiterEmail!}',
                      style: const TextStyle(
                        color: DjColors.green,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (application.notaEstado != null &&
              application.notaEstado!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: DjColors.wash,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: DjColors.line),
              ),
              child: Text(
                'Nota del reclutador: ${application.notaEstado!}',
                style: const TextStyle(
                  color: DjColors.ink,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          ...steps.asMap().entries.map((entry) {
            final idx = entry.key;
            final step = entry.value;
            final isLast = idx == steps.length - 1;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: step.reached ? DjColors.navy : DjColors.wash,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: step.reached ? DjColors.navy : DjColors.line,
                        ),
                      ),
                      child: Icon(
                        step.reached ? Icons.check : Icons.circle,
                        size: step.reached ? 13 : 6,
                        color: step.reached ? Colors.white : DjColors.muted,
                      ),
                    ),
                    if (!isLast)
                      Container(
                        width: 2,
                        height: 22,
                        color: step.reached ? DjColors.navy : DjColors.line,
                      ),
                  ],
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          step.title,
                          style: TextStyle(
                            color: step.reached ? DjColors.ink : DjColors.muted,
                            fontSize: 13,
                            fontWeight: step.reached
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                        if (step.dateLabel != null)
                          Text(
                            step.dateLabel!,
                            style: const TextStyle(
                              color: DjColors.muted,
                              fontSize: 11,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  List<_TimelineStep> _buildSteps() {
    final isClosed = application.estado == ApplicationStages.cerrada;
    final hasMatch = application.matchConfirmadoEn != null ||
        application.estado == ApplicationStages.matchConfirmado ||
        application.estado == ApplicationStages.enEntrevista;
    final hasInterview = application.enEntrevistaEn != null ||
        application.estado == ApplicationStages.enEntrevista;

    final steps = <_TimelineStep>[
      _TimelineStep(
        title: 'Postulación enviada · En revisión',
        reached: true,
        dateLabel: application.createdAt != null
            ? formatShortDate(application.createdAt!)
            : null,
      ),
    ];

    if (hasMatch || !isClosed) {
      steps.add(
        _TimelineStep(
          title: 'Match confirmado',
          reached: hasMatch,
          dateLabel: application.matchConfirmadoEn != null
              ? formatShortDate(application.matchConfirmadoEn!)
              : null,
        ),
      );
      steps.add(
        _TimelineStep(
          title: 'En entrevista',
          reached: hasInterview,
          dateLabel: application.enEntrevistaEn != null
              ? formatShortDate(application.enEntrevistaEn!)
              : null,
        ),
      );
    }

    if (isClosed) {
      steps.add(
        _TimelineStep(
          title: 'Proceso cerrado',
          reached: true,
          dateLabel: (application.cerradaEn ?? application.updatedAt) != null
              ? formatShortDate(
                  (application.cerradaEn ?? application.updatedAt)!,
                )
              : null,
        ),
      );
    }

    return steps;
  }
}

class _TimelineStep {
  final String title;
  final bool reached;
  final String? dateLabel;

  const _TimelineStep({
    required this.title,
    required this.reached,
    this.dateLabel,
  });
}
