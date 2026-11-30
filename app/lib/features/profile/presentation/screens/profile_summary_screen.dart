import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../auth/domain/entities/profiles.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/widgets/auth_error_banner.dart';
import '../../../../core/utils/date_helpers.dart';
import '../../../../core/presentation/theme.dart';
import '../../../../core/utils/salary_formatter.dart';
import '../../../../core/presentation/widgets/common.dart';

class ProfileSummaryScreen extends StatelessWidget {
  const ProfileSummaryScreen({super.key});

  String _getInitials(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: DjColors.muted),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: DjColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  color: DjColors.ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCandidateView(BuildContext context, CandidateProfile candidate) {
    final age = calculateAge(candidate.fechaNacimiento);
    final formattedDate = formatIsoDate(candidate.fechaNacimiento);
    final birthDateWithAge = '$formattedDate ($age años)';
    final resumen =
        (candidate.resumenPerfil == null ||
                candidate.resumenPerfil!.trim().isEmpty)
            ? 'Sin resumen'
            : candidate.resumenPerfil!.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Column(
            children: [
              CircleAvatar(
                radius: 40,
                backgroundColor: DjColors.navy,
                child: Text(
                  _getInitials(candidate.nombre),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                candidate.nombre,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: DjColors.ink,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                candidate.email,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: DjColors.muted,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 10),
              const StatusPill(
                label: 'Candidato',
                fg: DjColors.sky,
                bg: DjColors.tint,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        DjCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildInfoRow(
                icon: Icons.location_on_outlined,
                label: 'Ciudad',
                value: candidate.ciudad,
              ),
              const SizedBox(height: 16),
              const Divider(color: DjColors.line, height: 1),
              const SizedBox(height: 16),
              _buildInfoRow(
                icon: Icons.cake_outlined,
                label: 'Fecha de nacimiento',
                value: birthDateWithAge,
              ),
              const SizedBox(height: 16),
              const Divider(color: DjColors.line, height: 1),
              const SizedBox(height: 16),
              _buildInfoRow(
                icon: Icons.description_outlined,
                label: 'Resumen de perfil',
                value: resumen,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        DjCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Preferencias laborales',
                    style: TextStyle(
                      color: DjColors.ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  TextButton.icon(
                    key: const Key('btn_candidate_preferences'),
                    onPressed: () =>
                        Navigator.pushNamed(context, '/profile/preferences'),
                    icon: const Icon(Icons.tune, size: 16),
                    label: const Text('Configurar'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Modalidad: ${candidate.modalidadPreferida ?? 'Sin configurar'} · Nivel: ${candidate.seniority ?? 'Sin configurar'}',
                style: const TextStyle(color: DjColors.muted, fontSize: 13),
              ),
              const SizedBox(height: 4),
              Text(
                candidate.salarioMinimo != null
                    ? 'Expectativa salarial: Desde \$ ${formatThousands(candidate.salarioMinimo!)} COP'
                    : 'Expectativa salarial: Sin especificar',
                style: const TextStyle(color: DjColors.muted, fontSize: 13),
              ),
              if (candidate.tecnologias.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: candidate.tecnologias
                      .map(
                        (t) => StatusPill(
                          label: t.nombre,
                          fg: DjColors.navy,
                          bg: DjColors.tint,
                        ),
                      )
                      .toList(),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        DjCard(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Column(
            children: [
              _ToolTile(
                key: const Key('tile_deck_filters'),
                icon: Icons.filter_alt_outlined,
                title: 'Filtros del mazo',
                subtitle: 'Empresas bloqueadas y filtro salarial estricto',
                onTap: () =>
                    Navigator.pushNamed(context, '/profile/deck-filters'),
              ),
              const Divider(color: DjColors.line, height: 1),
              _ToolTile(
                key: const Key('tile_verification_codes'),
                icon: Icons.mark_email_read_outlined,
                title: 'Códigos de verificación',
                subtitle: 'Lee los códigos OTP que llegan a tu Gmail',
                onTap: () => Navigator.pushNamed(
                  context,
                  '/profile/verification-codes',
                ),
              ),
              const Divider(color: DjColors.line, height: 1),
              _ToolTile(
                key: const Key('tile_frequent_answers'),
                icon: Icons.question_answer_outlined,
                title: 'Respuestas frecuentes',
                subtitle: 'Banco que usa el agente para llenar formularios',
                onTap: () => Navigator.pushNamed(
                  context,
                  '/profile/frequent-answers',
                ),
              ),
              const Divider(color: DjColors.line, height: 1),
              _ToolTile(
                key: const Key('tile_ats_log'),
                icon: Icons.history,
                title: 'Bitácora ATS',
                subtitle: 'Registro auditable de lo que hizo el agente',
                onTap: () => Navigator.pushNamed(context, '/profile/ats-log'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRecruiterView(BuildContext context, RecruiterProfile recruiter) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Column(
            children: [
              CircleAvatar(
                radius: 40,
                backgroundColor: DjColors.navy,
                child: Text(
                  _getInitials(recruiter.nombre),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                recruiter.nombre,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: DjColors.ink,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                recruiter.email,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: DjColors.muted,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 10),
              const StatusPill(
                label: 'Reclutador',
                fg: DjColors.blue,
                bg: DjColors.tint,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        DjCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CompanyMark(
                    company: recruiter.empresa.nombre,
                    mono: recruiter.empresa.monograma,
                    size: 56,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Empresa',
                          style: TextStyle(
                            color: DjColors.muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          recruiter.empresa.nombre,
                          style: const TextStyle(
                            color: DjColors.ink,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Monograma: ${recruiter.empresa.monograma}',
                          style: const TextStyle(
                            color: DjColors.muted,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(color: DjColors.line, height: 1),
              const SizedBox(height: 14),
              const Text(
                'Descripción',
                style: TextStyle(
                  color: DjColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                recruiter.empresa.descripcion,
                style: const TextStyle(
                  color: DjColors.ink,
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _handleSignOut(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    await auth.signOut();
    if (!context.mounted) return;
    if (!auth.isAuthenticated && auth.error == null) {
      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (auth.loading ||
        auth.role == null ||
        (auth.role == UserRole.candidato && auth.candidate == null) ||
        (auth.role == UserRole.reclutador && auth.recruiter == null)) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(DjColors.navy),
          ),
        ),
      );
    }

    final isCandidato = auth.role == UserRole.candidato;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: FrostedTop(
        title: const Text(
          'Mi perfil',
          style: TextStyle(
            color: DjColors.ink,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined, color: DjColors.ink, size: 20),
            tooltip: 'Editar perfil',
            onPressed: () => Navigator.pushNamed(context, '/profile/edit'),
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: DjColors.muted, size: 20),
            tooltip: 'Cerrar sesión',
            onPressed: () => _handleSignOut(context),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (auth.error != null) ...[
                AuthErrorBanner(error: auth.error),
                const SizedBox(height: 16),
              ],
              if (isCandidato)
                _buildCandidateView(context, auth.candidate!)
              else
                _buildRecruiterView(context, auth.recruiter!),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  onPressed: () =>
                      Navigator.pushNamed(context, '/profile/edit'),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Editar perfil'),
                  style: FilledButton.styleFrom(
                    backgroundColor: DjColors.navy,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: () => _handleSignOut(context),
                  icon: const Icon(Icons.logout, size: 18),
                  label: const Text('Cerrar sesión'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: DjColors.errorInk,
                    side: const BorderSide(color: DjColors.errorLine),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ToolTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon, color: DjColors.navy),
        title: Text(
          title,
          style: const TextStyle(
            color: DjColors.ink,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(color: DjColors.muted, fontSize: 12),
        ),
        trailing: const Icon(Icons.chevron_right, color: DjColors.muted),
      ),
    );
  }
}
