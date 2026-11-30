import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../applications/domain/entities/application.dart';
import '../../../applications/presentation/providers/applications_provider.dart';
import '../../../applications/presentation/widgets/stage_badge_and_sheet.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../core/utils/date_helpers.dart';
import '../../../swipes/presentation/providers/swipes_provider.dart';
import '../../../notifications/presentation/widgets/notifications_bell.dart';
import '../../../../core/presentation/theme.dart';
import '../../../../core/presentation/widgets/common.dart';
import 'job_detail_screen.dart';
import '../../../applications/presentation/widgets/application_stage_style.dart';

class CandidateLikedJobsScreen extends StatefulWidget {
  const CandidateLikedJobsScreen({super.key});

  @override
  State<CandidateLikedJobsScreen> createState() =>
      _CandidateLikedJobsScreenState();
}

class _CandidateLikedJobsScreenState extends State<CandidateLikedJobsScreen> {
  bool _checkedInitialLoad = false;
  String? _selectedStageFilter; // null = Todas

  T? _maybeProvider<T>(BuildContext context, {bool listen = true}) {
    try {
      return Provider.of<T>(context, listen: listen);
    } on ProviderNotFoundException {
      return null;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_checkedInitialLoad) {
      _checkedInitialLoad = true;
      final swipes = context.read<SwipesProvider>();
      final apps = _maybeProvider<ApplicationsProvider>(context, listen: false);
      final needsSwipes = !swipes.initialized && !swipes.loading;
      final needsApps =
          apps != null && !apps.candidateInitialized && !apps.loading;
      if (needsSwipes || needsApps) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _refresh();
        });
      }
    }
  }

  Future<void> _refresh() async {
    final candidate = context.read<AuthProvider>().candidate;
    if (candidate == null) return;
    final swipes = context.read<SwipesProvider>();
    final apps = _maybeProvider<ApplicationsProvider>(context, listen: false);

    await Future.wait([
      swipes.cargarDeckYSwipes(
        usuarioId: candidate.id,
        candidate: candidate,
      ),
      if (apps != null) apps.cargarPostulacionesYMatchesCandidato(candidate.id),
    ]);
  }

  List<CandidateApplicationRecord> _mergeApplications(
    SwipesProvider swipes,
    ApplicationsProvider? apps,
  ) {
    final liked = swipes.likedSwipes;
    final fromApps = apps?.postulacionesCandidato ?? const [];
    if (fromApps.isEmpty) {
      return liked.map(CandidateApplicationRecord.fromSwipeFallback).toList();
    }

    final swipeVacancies = <String, CandidateApplicationRecord>{};
    for (final s in liked) {
      swipeVacancies[s.vacanteId] = CandidateApplicationRecord.fromSwipeFallback(s);
    }

    final result = <CandidateApplicationRecord>[];
    final seenVacancyIds = <String>{};

    for (final record in fromApps) {
      seenVacancyIds.add(record.vacanteId);
      final fallback = swipeVacancies[record.vacanteId];
      result.add(
        record.vacante != null || fallback == null
            ? record
            : record.copyWith(
                vacante: fallback.vacante,
                swipeId: record.swipeId ?? fallback.swipeId,
              ),
      );
    }

    for (final s in liked) {
      if (!seenVacancyIds.contains(s.vacanteId)) {
        result.add(CandidateApplicationRecord.fromSwipeFallback(s));
      }
    }

    result.sort((a, b) {
      final da = a.updatedAt ?? a.createdAt;
      final db = b.updatedAt ?? b.createdAt;
      if (da == null && db == null) return 0;
      if (da == null) return 1;
      if (db == null) return -1;
      return db.compareTo(da);
    });

    return result;
  }

  String _formatApplicationDate(CandidateApplicationRecord app) {
    final updated = app.updatedAt;
    final created = app.createdAt;
    if (updated != null &&
        created != null &&
        updated.difference(created).abs() > const Duration(minutes: 1)) {
      return 'Actualizado el ${formatShortDate(updated)}';
    }
    if (created != null) {
      return 'Postulado el ${formatShortDate(created)}';
    }
    if (updated != null) {
      return 'Actualizado el ${formatShortDate(updated)}';
    }
    return 'Postulación reciente';
  }

  @override
  Widget build(BuildContext context) {
    final swipes = context.watch<SwipesProvider>();
    final apps = _maybeProvider<ApplicationsProvider>(context);
    final applications = _mergeApplications(swipes, apps);
    final matchesCount = apps?.matchesActivos.length ?? 0;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: FrostedTop(
        title: const Text(
          'Mis postulaciones',
          style: TextStyle(
            color: DjColors.ink,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          const NotificationsBell(),
          if (apps != null)
            TextButton.icon(
              key: const Key('btn_candidate_matches'),
              onPressed: () => Navigator.pushNamed(context, '/matches'),
              icon: const Icon(
                Icons.handshake_outlined,
                color: DjColors.navy,
                size: 18,
              ),
              label: Text(
                matchesCount > 0 ? 'Matches ($matchesCount)' : 'Matches',
                style: const TextStyle(
                  color: DjColors.navy,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          IconButton(
            key: const Key('btn_liked_jobs_refresh'),
            icon: const Icon(Icons.refresh, color: DjColors.ink, size: 20),
            tooltip: 'Actualizar postulaciones',
            onPressed: (swipes.loading || (apps?.loading ?? false))
                ? null
                : _refresh,
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: DjColors.navy,
          onRefresh: _refresh,
          child: _buildBody(context, swipes, apps, applications),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    SwipesProvider swipes,
    ApplicationsProvider? apps,
    List<CandidateApplicationRecord> applications,
  ) {
    final isLoading = swipes.loading || (apps?.loading ?? false);
    final error = apps?.error ?? swipes.error;

    if (isLoading && applications.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(DjColors.navy),
        ),
      );
    }

    if (error != null && applications.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 60),
          const Icon(
            Icons.cloud_off_outlined,
            size: 48,
            color: DjColors.errorInk,
          ),
          const SizedBox(height: 16),
          Text(
            error,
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

    if (applications.isEmpty) {
      return ListView(
        key: const Key('empty_liked_jobs_view'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 64),
        children: [
          Center(
            child: Container(
              width: 84,
              height: 84,
              decoration: const BoxDecoration(
                color: DjColors.wash,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.work_outline,
                size: 40,
                color: DjColors.navy,
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Aún no tienes vacantes de interés',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: DjColors.ink,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Cuando deslices a la derecha o pulses Postular en una oferta del Deck, aparecerá aquí para hacerle seguimiento.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: DjColors.muted,
              fontSize: 14,
              height: 1.45,
            ),
          ),
        ],
      );
    }

    final counts = <String, int>{
      for (final stage in ApplicationStages.all) stage: 0,
    };
    for (final app in applications) {
      counts[app.estado] = (counts[app.estado] ?? 0) + 1;
    }

    final filtered = _selectedStageFilter == null
        ? applications
        : applications.where((a) => a.estado == _selectedStageFilter).toList();

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: Row(
            children: [
              _StageFilterChip(
                key: const Key('filter_stage_todas'),
                label: 'Todas (${applications.length})',
                selected: _selectedStageFilter == null,
                onTap: () => setState(() => _selectedStageFilter = null),
              ),
              const SizedBox(width: 8),
              ...ApplicationStages.all.map((stage) {
                final meta = applicationStageMeta(stage);
                final count = counts[stage] ?? 0;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _StageFilterChip(
                    key: Key('filter_stage_$stage'),
                    label: '${meta.label} ($count)',
                    selected: _selectedStageFilter == stage,
                    onTap: () => setState(() => _selectedStageFilter = stage),
                  ),
                );
              }),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? ListView(
                  key: const Key('empty_filtered_applications_view'),
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 56,
                  ),
                  children: [
                    const Text(
                      'No hay postulaciones en esta etapa',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: DjColors.ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Cambia el filtro superior para consultar todas tus postulaciones.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: DjColors.muted, fontSize: 13),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: OutlinedButton(
                        onPressed: () =>
                            setState(() => _selectedStageFilter = null),
                        child: const Text('Ver todas'),
                      ),
                    ),
                  ],
                )
              : ListView.separated(
                  key: const Key('liked_jobs_list'),
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                  itemCount: filtered.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 14),
                  itemBuilder: (context, index) {
                    final app = filtered[index];
                    final vacante = app.vacante;
                    if (vacante == null) {
                      return const SizedBox.shrink();
                    }
                    final empresaNombre =
                        vacante.empresa?.nombre ?? 'Empresa verificada';
                    final empresaMono = vacante.empresa?.monograma ??
                        (empresaNombre.isNotEmpty
                            ? empresaNombre[0].toUpperCase()
                            : 'E');

                    return InkWell(
                      key: Key('liked_job_card_${vacante.id ?? app.id}'),
                      borderRadius: BorderRadius.circular(24),
                      onTap: () => Navigator.pushNamed(
                        context,
                        '/vacancies/detail',
                        arguments: JobDetailArguments(
                          vacancy: vacante,
                          showActions: false,
                          application: app,
                        ),
                      ),
                      child: DjCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CompanyMark(
                                  company: empresaNombre,
                                  mono: empresaMono,
                                  size: 46,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        empresaNombre,
                                        style: const TextStyle(
                                          color: DjColors.muted,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        vacante.titulo,
                                        style: const TextStyle(
                                          color: DjColors.ink,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ApplicationStagePill(estado: app.estado),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 12,
                              runSpacing: 6,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.work_history_outlined,
                                      size: 15,
                                      color: DjColors.blue,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      vacante.modalidad,
                                      style: const TextStyle(
                                        color: DjColors.ink,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.location_on_outlined,
                                      size: 15,
                                      color: DjColors.muted,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      vacante.ubicacion,
                                      style: const TextStyle(
                                        color: DjColors.muted,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            if (app.notaEstado != null &&
                                app.notaEstado!.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: DjColors.wash,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: DjColors.line),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(
                                      Icons.sticky_note_2_outlined,
                                      size: 15,
                                      color: DjColors.blue,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        app.notaEstado!,
                                        style: const TextStyle(
                                          color: DjColors.ink,
                                          fontSize: 12,
                                          height: 1.4,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            if (app.recruiterEmail != null &&
                                app.recruiterEmail!.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.mail_outline,
                                    size: 14,
                                    color: DjColors.green,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Contacto: ${app.recruiterEmail!}',
                                      style: const TextStyle(
                                        color: DjColors.green,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            const SizedBox(height: 10),
                            const Divider(color: DjColors.line, height: 1),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.schedule_outlined,
                                      size: 14,
                                      color: DjColors.muted,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      _formatApplicationDate(app),
                                      style: const TextStyle(
                                        color: DjColors.muted,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                const Icon(
                                  Icons.chevron_right,
                                  size: 18,
                                  color: DjColors.muted,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _StageFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _StageFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: DjColors.navy,
      backgroundColor: DjColors.wash,
      labelStyle: TextStyle(
        color: selected ? Colors.white : DjColors.ink,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: selected ? DjColors.navy : DjColors.line),
      ),
    );
  }
}
