import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../auth/domain/entities/profiles.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../core/utils/date_helpers.dart';
import '../../../../core/presentation/theme.dart';
import '../../../../core/presentation/widgets/common.dart';
import '../../domain/entities/interview.dart';
import '../providers/interviews_provider.dart';
import 'schedule_interview_screen.dart';
import '../widgets/interview_status_style.dart';

class InterviewsScreen extends StatefulWidget {
  const InterviewsScreen({super.key});

  @override
  State<InterviewsScreen> createState() => _InterviewsScreenState();
}

class _InterviewsScreenState extends State<InterviewsScreen> {
  bool _initialLoaded = false;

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
    if (!_initialLoaded) {
      _initialLoaded = true;
      final provider = _maybeProvider<InterviewsProvider>(context, listen: false);
      if (provider != null && !provider.initialized && !provider.loading) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _refresh();
        });
      }
    }
  }

  Future<void> _refresh() async {
    final provider = _maybeProvider<InterviewsProvider>(context, listen: false);
    if (provider == null) return;
    final auth = context.read<AuthProvider>();
    final role = auth.role;
    if (role == null) return;
    final userId = role == UserRole.candidato
        ? auth.candidate?.id
        : auth.recruiter?.id;
    if (userId == null) return;

    await provider.cargarEntrevistas(
      userId: userId,
      role: role,
      empresaId: auth.recruiter?.empresa.id,
    );
  }

  Future<void> _openReschedule(InterviewRecord interview) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ScheduleInterviewScreen(
          args: ScheduleInterviewArguments(
            matchId: interview.matchId,
            postulacionId: interview.postulacionId,
            vacanteId: interview.vacanteId,
            candidateName: interview.candidate?.nombre ?? 'Candidato',
            candidateEmail: interview.candidate?.email,
            vacancyTitle: interview.vacante?.titulo ?? 'Vacante',
            existingInterview: interview,
          ),
        ),
      ),
    );
    if (result == true && mounted) {
      await _refresh();
    }
  }

  Future<void> _handleMarkRealizada(InterviewRecord interview) async {
    final provider = context.read<InterviewsProvider>();
    final ok = await provider.marcarComoRealizada(interview.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Entrevista marcada como realizada'
              : (provider.error ?? 'No pudimos actualizar la entrevista'),
        ),
        backgroundColor: ok ? DjColors.navy : DjColors.errorInk,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _handleCancel(InterviewRecord interview) async {
    final confirmedReason = await showDialog<String>(
      context: context,
      builder: (_) => _CancelInterviewDialog(
        vacancyTitle: interview.vacante?.titulo ?? 'esta vacante',
      ),
    );

    if (confirmedReason == null || !mounted) return;

    final provider = context.read<InterviewsProvider>();
    final ok = await provider.cancelarEntrevista(
      entrevistaId: interview.id,
      motivo: confirmedReason,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Entrevista cancelada'
              : (provider.error ?? 'No pudimos cancelar la entrevista'),
        ),
        backgroundColor: ok ? DjColors.navy : DjColors.errorInk,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _handleCandidateNote(InterviewRecord interview) async {
    final savedNote = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _CandidateNoteSheet(
        vacancyTitle: interview.vacante?.titulo ?? 'Vacante',
        etapa: interview.etapa,
        initialNote: interview.notaCandidato ?? '',
      ),
    );

    if (savedNote == null || !mounted) return;

    final provider = context.read<InterviewsProvider>();
    final ok = await provider.guardarNotaCandidato(
      entrevistaId: interview.id,
      nota: savedNote,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Balance personal guardado'
              : (provider.error ?? 'No pudimos guardar tu nota personal'),
        ),
        backgroundColor: ok ? DjColors.navy : DjColors.errorInk,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _copyAccess(String detail) async {
    await Clipboard.setData(ClipboardData(text: detail));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Detalle de acceso copiado al portapapeles'),
        backgroundColor: DjColors.navy,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final provider = _maybeProvider<InterviewsProvider>(context);
    final role = auth.role ?? UserRole.candidato;
    final canPop = Navigator.of(context).canPop();

    if (provider == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: FrostedTop(
          leading: canPop
              ? Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Center(
                    child: CircleBack(onTap: () => Navigator.pop(context)),
                  ),
                )
              : null,
          title: const Text(
            'Entrevistas',
            style: TextStyle(
              color: DjColors.ink,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        body: _buildEmptyView(context, role),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: FrostedTop(
        leading: canPop
            ? Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Center(
                  child: CircleBack(onTap: () => Navigator.pop(context)),
                ),
              )
            : null,
        title: const Text(
          'Entrevistas',
          style: TextStyle(
            color: DjColors.ink,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          TextButton.icon(
            key: const Key('btn_interviews_matches'),
            onPressed: () async {
              await Navigator.of(context).pushNamed('/matches');
              if (mounted) await _refresh();
            },
            icon: const Icon(
              Icons.handshake_outlined,
              color: DjColors.navy,
              size: 18,
            ),
            label: Text(
              role == UserRole.reclutador ? 'Agendar' : 'Matches',
              style: const TextStyle(
                color: DjColors.navy,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          IconButton(
            key: const Key('btn_interviews_refresh'),
            icon: const Icon(Icons.refresh, color: DjColors.ink, size: 20),
            tooltip: 'Actualizar entrevistas',
            onPressed: provider.loading ? null : _refresh,
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: DjColors.navy,
          onRefresh: _refresh,
          child: _buildBody(context, provider, role),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    InterviewsProvider provider,
    UserRole role,
  ) {
    final all = provider.entrevistas;

    if (provider.loading && all.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(DjColors.navy),
        ),
      );
    }

    if (provider.error != null && all.isEmpty) {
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

    if (all.isEmpty) {
      return _buildEmptyView(context, role);
    }

    final proximas = provider.proximas;
    final historial = provider.historial;

    return ListView(
      key: const Key('interviews_list'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        _SectionHeader(
          key: const Key('section_upcoming_interviews'),
          title: 'Próximas (${proximas.length})',
          subtitle: 'Ordenadas por la cita más cercana',
        ),
        const SizedBox(height: 10),
        if (proximas.isEmpty)
          _EmptyGroupBanner(
            text: 'No tienes entrevistas próximas programadas en este momento.',
          )
        else
          ...proximas.map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _InterviewCard(
                interview: e,
                role: role,
                submitting: provider.submitting,
                onCopyAccess: () => _copyAccess(e.detalleAcceso),
                onReschedule: role == UserRole.reclutador
                    ? () => _openReschedule(e)
                    : null,
                onMarkRealizada: role == UserRole.reclutador
                    ? () => _handleMarkRealizada(e)
                    : null,
                onCancel: role == UserRole.reclutador
                    ? () => _handleCancel(e)
                    : null,
              ),
            ),
          ),
        const SizedBox(height: 14),
        _SectionHeader(
          key: const Key('section_past_interviews'),
          title: 'Realizadas o canceladas (${historial.length})',
          subtitle: 'Historial y apuntes de tus procesos',
        ),
        const SizedBox(height: 10),
        if (historial.isEmpty)
          _EmptyGroupBanner(
            text: 'Aún no registras entrevistas realizadas o canceladas.',
          )
        else
          ...historial.map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _InterviewCard(
                interview: e,
                role: role,
                submitting: provider.submitting,
                onCopyAccess: () => _copyAccess(e.detalleAcceso),
                onCandidateNote:
                    role == UserRole.candidato && e.isRealizada
                        ? () => _handleCandidateNote(e)
                        : null,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildEmptyView(BuildContext context, UserRole role) {
    final isCandidate = role == UserRole.candidato;
    return ListView(
      key: const Key('empty_interviews_view'),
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
            child: const Icon(
              Icons.event_note_outlined,
              size: 40,
              color: DjColors.navy,
            ),
          ),
        ),
        const SizedBox(height: 22),
        const Text(
          'Aún no tienes entrevistas agendadas',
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
              ? 'Las entrevistas se habilitan a partir de un match activo: cuando una empresa apruebe tu postulación y agende la cita, aparecerá aquí con su enlace o ubicación.'
              : 'Las entrevistas se habilitan a partir de un match activo. Aprueba a un candidato postulado y programa una cita desde la sección de Matches.',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: DjColors.muted,
            fontSize: 14,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: FilledButton.icon(
            key: const Key('btn_empty_interviews_matches'),
            onPressed: () async {
              await Navigator.of(context).pushNamed('/matches');
              if (mounted) await _refresh();
            },
            icon: const Icon(Icons.handshake_outlined, size: 18),
            label: Text(
              isCandidate ? 'Ver mis matches' : 'Ir a Mis matches',
            ),
            style: FilledButton.styleFrom(
              backgroundColor: DjColors.navy,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionHeader({
    super.key,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: DjColors.ink,
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: const TextStyle(
            color: DjColors.muted,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _EmptyGroupBanner extends StatelessWidget {
  final String text;

  const _EmptyGroupBanner({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: DjColors.wash,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: DjColors.line),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: DjColors.muted,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _InterviewCard extends StatelessWidget {
  final InterviewRecord interview;
  final UserRole role;
  final bool submitting;
  final VoidCallback onCopyAccess;
  final VoidCallback? onReschedule;
  final VoidCallback? onMarkRealizada;
  final VoidCallback? onCancel;
  final VoidCallback? onCandidateNote;

  const _InterviewCard({
    required this.interview,
    required this.role,
    required this.submitting,
    required this.onCopyAccess,
    this.onReschedule,
    this.onMarkRealizada,
    this.onCancel,
    this.onCandidateNote,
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
    final isCandidate = role == UserRole.candidato;
    final vacante = interview.vacante;
    final empresaNombre = vacante?.empresa?.nombre ?? 'Empresa verificada';
    final empresaMono = vacante?.empresa?.monograma ??
        (empresaNombre.isNotEmpty ? empresaNombre[0].toUpperCase() : 'E');
    final cargo = vacante?.titulo ?? 'Vacante';
    final statusMeta = interviewStatusMeta(interview.estado);
    final isVirtual = interview.modalidad == InterviewModalities.virtual;

    final primaryTitle =
        isCandidate ? empresaNombre : (interview.candidate?.nombre ?? 'Candidato');
    final secondaryTitle = cargo;

    return DjCard(
      key: Key('interview_card_${interview.id}'),
      padding: const EdgeInsets.all(16),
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
                  size: 44,
                )
              else
                CircleAvatar(
                  radius: 22,
                  backgroundColor: DjColors.navy,
                  child: Text(
                    _initials(interview.candidate?.nombre ?? '?'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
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
                      primaryTitle,
                      style: const TextStyle(
                        color: DjColors.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      secondaryTitle,
                      style: const TextStyle(
                        color: DjColors.muted,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusMeta.bg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: statusMeta.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusMeta.icon, size: 13, color: statusMeta.fg),
                    const SizedBox(width: 4),
                    Text(
                      statusMeta.label,
                      style: TextStyle(
                        color: statusMeta.fg,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              StatusPill(
                label: interview.etapa,
                fg: DjColors.blue,
                bg: DjColors.tint,
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: DjColors.wash,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: DjColors.line),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isVirtual
                          ? Icons.videocam_outlined
                          : Icons.location_on_outlined,
                      size: 13,
                      color: DjColors.ink,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      interview.modalidad,
                      style: const TextStyle(
                        color: DjColors.ink,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.schedule_outlined,
                size: 15,
                color: DjColors.navy,
              ),
              const SizedBox(width: 6),
              Text(
                formatShortDateTime(interview.fechaHora),
                style: const TextStyle(
                  color: DjColors.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: DjColors.wash,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: DjColors.line),
            ),
            child: Row(
              children: [
                Icon(
                  isVirtual ? Icons.link : Icons.place_outlined,
                  size: 16,
                  color: DjColors.blue,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isVirtual ? 'Enlace de la reunión' : 'Lugar del encuentro',
                        style: const TextStyle(
                          color: DjColors.muted,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        interview.detalleAcceso,
                        style: const TextStyle(
                          color: DjColors.ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Copiar detalle de acceso',
                  onPressed: onCopyAccess,
                  icon: const Icon(
                    Icons.copy_outlined,
                    size: 16,
                    color: DjColors.muted,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
          if (interview.notasPreparacion != null &&
              interview.notasPreparacion!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: DjColors.tint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Preparación: ${interview.notasPreparacion!}',
                style: const TextStyle(
                  color: DjColors.navy,
                  fontSize: 12,
                  height: 1.4,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          if (interview.isCancelada &&
              interview.motivoCancelacion != null &&
              interview.motivoCancelacion!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: DjColors.errorBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: DjColors.errorLine),
              ),
              child: Text(
                'Motivo de cancelación: ${interview.motivoCancelacion!}',
                style: const TextStyle(
                  color: DjColors.errorInk,
                  fontSize: 12,
                  height: 1.4,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          if (isCandidate &&
              interview.notaCandidato != null &&
              interview.notaCandidato!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: DjColors.greenBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: DjColors.green.withValues(alpha: 0.25),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Mi balance personal',
                    style: TextStyle(
                      color: DjColors.green,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    interview.notaCandidato!,
                    style: const TextStyle(
                      color: DjColors.ink,
                      fontSize: 12,
                      height: 1.45,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (onReschedule != null ||
              onMarkRealizada != null ||
              onCancel != null ||
              onCandidateNote != null) ...[
            const SizedBox(height: 12),
            const Divider(color: DjColors.line, height: 1),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (onMarkRealizada != null)
                  FilledButton.icon(
                    key: Key('btn_mark_done_${interview.id}'),
                    onPressed: submitting ? null : onMarkRealizada,
                    icon: const Icon(Icons.check_circle_outline, size: 16),
                    label: const Text('Marcar realizada'),
                    style: FilledButton.styleFrom(
                      backgroundColor: DjColors.green,
                      foregroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                if (onReschedule != null)
                  OutlinedButton.icon(
                    key: Key('btn_reschedule_${interview.id}'),
                    onPressed: submitting ? null : onReschedule,
                    icon: const Icon(Icons.edit_calendar_outlined, size: 16),
                    label: const Text('Reprogramar'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: DjColors.navy,
                      side: const BorderSide(color: DjColors.line),
                      visualDensity: VisualDensity.compact,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                if (onCancel != null)
                  OutlinedButton.icon(
                    key: Key('btn_cancel_interview_${interview.id}'),
                    onPressed: submitting ? null : onCancel,
                    icon: const Icon(Icons.cancel_outlined, size: 16),
                    label: const Text('Cancelar'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: DjColors.errorInk,
                      side: const BorderSide(color: DjColors.errorLine),
                      visualDensity: VisualDensity.compact,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                if (onCandidateNote != null)
                  FilledButton.icon(
                    key: Key('btn_candidate_note_${interview.id}'),
                    onPressed: submitting ? null : onCandidateNote,
                    icon: const Icon(Icons.note_alt_outlined, size: 16),
                    label: Text(
                      (interview.notaCandidato != null &&
                              interview.notaCandidato!.isNotEmpty)
                          ? 'Editar balance personal'
                          : 'Registrar balance personal',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: DjColors.navy,
                      foregroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CancelInterviewDialog extends StatefulWidget {
  final String vacancyTitle;

  const _CancelInterviewDialog({required this.vacancyTitle});

  @override
  State<_CancelInterviewDialog> createState() => _CancelInterviewDialogState();
}

class _CancelInterviewDialogState extends State<_CancelInterviewDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text(
        'Cancelar entrevista',
        style: TextStyle(
          color: DjColors.ink,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Indica al candidato el motivo de cancelación para ${widget.vacancyTitle}.',
                style: const TextStyle(
                  color: DjColors.muted,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('field_cancel_reason'),
                controller: _controller,
                maxLines: 3,
                maxLength: 280,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Debes indicar el motivo de la cancelación';
                  }
                  if (val.trim().length > 280) {
                    return 'El motivo no puede superar los 280 caracteres';
                  }
                  return null;
                },
                decoration: InputDecoration(
                  hintText: 'Ej. Reajuste de agenda del equipo técnico...',
                  hintStyle: const TextStyle(
                    color: DjColors.muted,
                    fontSize: 13,
                  ),
                  filled: true,
                  fillColor: DjColors.wash,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: DjColors.line),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Volver'),
        ),
        FilledButton(
          key: const Key('btn_confirm_cancel_interview'),
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              Navigator.of(context).pop(_controller.text.trim());
            }
          },
          style: FilledButton.styleFrom(
            backgroundColor: DjColors.errorInk,
            foregroundColor: Colors.white,
          ),
          child: const Text('Confirmar cancelación'),
        ),
      ],
    );
  }
}

class _CandidateNoteSheet extends StatefulWidget {
  final String vacancyTitle;
  final String etapa;
  final String initialNote;

  const _CandidateNoteSheet({
    required this.vacancyTitle,
    required this.etapa,
    required this.initialNote,
  });

  @override
  State<_CandidateNoteSheet> createState() => _CandidateNoteSheetState();
}

class _CandidateNoteSheetState extends State<_CandidateNoteSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialNote);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                'Mi balance de entrevista',
                style: TextStyle(
                  color: DjColors.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.vacancyTitle} · ${widget.etapa}',
                style: const TextStyle(
                  color: DjColors.muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('field_candidate_note'),
                controller: _controller,
                maxLines: 4,
                maxLength: 500,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Escribe una nota personal antes de guardar';
                  }
                  if (val.trim().length > 500) {
                    return 'La nota personal no puede superar los 500 caracteres';
                  }
                  return null;
                },
                decoration: InputDecoration(
                  hintText:
                      '¿Cómo te sentiste en la entrevista? ¿Qué preguntas o temas deseas reforzar?',
                  hintStyle: const TextStyle(
                    color: DjColors.muted,
                    fontSize: 13,
                  ),
                  filled: true,
                  fillColor: DjColors.wash,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: DjColors.line),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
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
                      key: const Key('btn_save_candidate_note'),
                      onPressed: () {
                        if (_formKey.currentState?.validate() ?? false) {
                          Navigator.of(context).pop(_controller.text.trim());
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: DjColors.navy,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text(
                        'Guardar balance',
                        style: TextStyle(fontWeight: FontWeight.w700),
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
