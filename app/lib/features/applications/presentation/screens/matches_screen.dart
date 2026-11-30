import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../auth/domain/entities/profiles.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../core/utils/date_helpers.dart';
import '../../../interviews/presentation/screens/interviews_screen.dart';
import '../../../../core/presentation/theme.dart';
import '../../../vacancies/presentation/screens/job_detail_screen.dart';
import '../../../../core/presentation/widgets/common.dart';
import '../../domain/entities/application.dart';
import '../providers/applications_provider.dart';
import '../widgets/stage_badge_and_sheet.dart';

class MatchesScreen extends StatefulWidget {
  const MatchesScreen({super.key});

  @override
  State<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends State<MatchesScreen> {
  bool _initialLoaded = false;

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
    final auth = context.read<AuthProvider>();
    final role = auth.role;
    if (role == null) return;
    final userId = role == UserRole.candidato
        ? auth.candidate?.id
        : auth.recruiter?.id;
    if (userId == null) return;

    await context.read<ApplicationsProvider>().cargarMatches(
          userId: userId,
          role: role,
          empresaId: auth.recruiter?.empresa.id,
        );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final provider = context.watch<ApplicationsProvider>();
    final role = auth.role ?? UserRole.candidato;
    final matches = provider.matchesActivos;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: FrostedTop(
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Center(child: CircleBack(onTap: () => Navigator.pop(context))),
        ),
        title: const Text(
          'Mis matches',
          style: TextStyle(
            color: DjColors.ink,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            key: const Key('btn_matches_interviews'),
            icon: const Icon(
              Icons.event_note_outlined,
              color: DjColors.navy,
              size: 20,
            ),
            tooltip: 'Agenda de entrevistas',
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const InterviewsScreen()),
              );
              if (mounted) await _refresh();
            },
          ),
          IconButton(
            key: const Key('btn_matches_refresh'),
            icon: const Icon(Icons.refresh, color: DjColors.ink, size: 20),
            tooltip: 'Actualizar matches',
            onPressed: provider.loading ? null : _refresh,
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: DjColors.navy,
          onRefresh: _refresh,
          child: _buildBody(context, provider, role, matches),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ApplicationsProvider provider,
    UserRole role,
    List<MatchRecord> matches,
  ) {
    if (provider.loading && matches.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(DjColors.navy),
        ),
      );
    }

    if (provider.error != null && matches.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 56),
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

    if (matches.isEmpty) {
      final isCandidate = role == UserRole.candidato;
      return ListView(
        key: const Key('empty_matches_view'),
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
                Icons.handshake_outlined,
                size: 40,
                color: DjColors.navy,
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Aún no tienes matches activos',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: DjColors.ink,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            isCandidate
                ? 'Cuando una empresa apruebe una de tus postulaciones, verás aquí la conexión confirmada con su correo de contacto.'
                : 'Aprueba candidatos interesados desde tus vacantes para generar matches bidireccionales y coordinar entrevistas.',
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
      key: const Key('matches_list'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      itemCount: matches.length,
      separatorBuilder: (context, index) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final match = matches[index];
        return _MatchCard(
          match: match,
          role: role,
          onOpenDetail: match.vacante == null || role != UserRole.candidato
              ? null
              : () {
                  final appRecord = context
                      .read<ApplicationsProvider>()
                      .postulacionPorVacante(match.vacanteId);
                  Navigator.pushNamed(
                    context,
                    '/vacancies/detail',
                    arguments: JobDetailArguments(
                      vacancy: match.vacante!,
                      showActions: false,
                      application: appRecord ??
                          CandidateApplicationRecord(
                            id: match.postulacionId ?? match.id,
                            usuarioId: match.usuarioId,
                            vacanteId: match.vacanteId,
                            matchId: match.id,
                            matchActivo: match.activo,
                            estado: match.estadoPostulacion,
                            notaEstado: match.notaEstado,
                            createdAt: match.createdAt,
                            updatedAt: match.createdAt,
                            matchConfirmadoEn: match.createdAt,
                            vacante: match.vacante,
                            recruiterName: match.recruiterName,
                            recruiterEmail: match.recruiterEmail,
                          ),
                    ),
                  );
                },
          onUpdateStage: (role != UserRole.reclutador ||
                  match.postulacionId == null)
              ? null
              : () async {
                  final name = match.candidate?.nombre ?? 'Candidato';
                  final roleTitle = match.vacante?.titulo ?? 'Vacante';
                  final ok = await showApplicationStageSheet(
                    context,
                    postulacionId: match.postulacionId!,
                    currentStage: match.estadoPostulacion,
                    currentNote: match.notaEstado,
                    vacanteId: match.vacanteId,
                    subjectName: '$name · $roleTitle',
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
          onScheduleInterview: role != UserRole.reclutador
              ? null
              : () async {
                  final scheduled = await handleScheduleInterviewHook(
                    context,
                    matchId: match.id,
                    candidateName: match.candidate?.nombre ?? 'Candidato',
                    candidateEmail: match.candidate?.email,
                    vacancyTitle: match.vacante?.titulo ?? 'Vacante',
                    vacanteId: match.vacanteId,
                    postulacionId: match.postulacionId,
                  );
                  if (scheduled && mounted) {
                    await _refresh();
                  }
                },
        );
      },
    );
  }
}

class _MatchCard extends StatelessWidget {
  final MatchRecord match;
  final UserRole role;
  final VoidCallback? onOpenDetail;
  final VoidCallback? onUpdateStage;
  final VoidCallback? onScheduleInterview;

  const _MatchCard({
    required this.match,
    required this.role,
    this.onOpenDetail,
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
    final vacante = match.vacante;
    final empresaNombre = vacante?.empresa?.nombre ?? 'Empresa verificada';
    final empresaMono = vacante?.empresa?.monograma ??
        (empresaNombre.isNotEmpty ? empresaNombre[0].toUpperCase() : 'E');
    final titulo = vacante?.titulo ?? 'Vacante';
    final dateText = match.createdAt != null
        ? 'Match el ${formatShortDate(match.createdAt!)}'
        : 'Match reciente';
    final counterpartEmail = match.counterpartEmailFor(role);

    final isCandidate = role == UserRole.candidato;
    final primaryTitle = isCandidate
        ? titulo
        : (match.candidate?.nombre ?? 'Candidato');
    final secondaryTitle = isCandidate ? empresaNombre : titulo;

    final cardContent = DjCard(
      key: Key('match_card_${match.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isCandidate)
                CompanyMark(
                  company: empresaNombre,
                  mono: empresaMono,
                  size: 46,
                )
              else
                CircleAvatar(
                  radius: 23,
                  backgroundColor: DjColors.navy,
                  child: Text(
                    _initials(match.candidate?.nombre ?? '?'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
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
                      secondaryTitle,
                      style: const TextStyle(
                        color: DjColors.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      primaryTitle,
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
              ApplicationStagePill(estado: match.estadoPostulacion),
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
                    Icons.event_note_outlined,
                    size: 14,
                    color: DjColors.muted,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    dateText,
                    style: const TextStyle(
                      color: DjColors.muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              if (vacante != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.work_outline,
                      size: 14,
                      color: DjColors.blue,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${vacante.modalidad} · ${vacante.ubicacion}',
                      style: const TextStyle(
                        color: DjColors.ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          if (counterpartEmail != null && counterpartEmail.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: DjColors.tint,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.mail_outline,
                    size: 16,
                    color: DjColors.navy,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      counterpartEmail,
                      style: const TextStyle(
                        color: DjColors.navy,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (match.notaEstado != null && match.notaEstado!.isNotEmpty) ...[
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
                match.notaEstado!,
                style: const TextStyle(
                  color: DjColors.ink,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ),
          ],
          if (onUpdateStage != null || onScheduleInterview != null) ...[
            const SizedBox(height: 12),
            const Divider(color: DjColors.line, height: 1),
            const SizedBox(height: 10),
            Row(
              children: [
                if (onUpdateStage != null)
                  Expanded(
                    child: OutlinedButton(
                      key: Key('btn_match_stage_${match.id}'),
                      onPressed: onUpdateStage,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: DjColors.navy,
                        side: const BorderSide(color: DjColors.line),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: const Text(
                        'Actualizar etapa',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                if (onUpdateStage != null && onScheduleInterview != null)
                  const SizedBox(width: 10),
                if (onScheduleInterview != null)
                  Expanded(
                    child: FilledButton(
                      key: Key('btn_match_schedule_${match.id}'),
                      onPressed: onScheduleInterview,
                      style: FilledButton.styleFrom(
                        backgroundColor: DjColors.navy,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: const Text(
                        'Agendar entrevista',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );

    if (onOpenDetail == null) {
      return cardContent;
    }

    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onOpenDetail,
      child: cardContent,
    );
  }
}
