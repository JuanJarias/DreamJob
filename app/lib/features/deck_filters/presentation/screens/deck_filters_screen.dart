import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/widgets/auth_error_banner.dart';
import '../../../../core/utils/date_helpers.dart';
import '../../../../core/presentation/theme.dart';
import '../../../../core/utils/salary_formatter.dart';
import '../../../../core/presentation/widgets/common.dart';
import '../../domain/entities/deck_filters.dart';
import '../providers/deck_filters_provider.dart';
import '../providers/deck_reload.dart';

class DeckFiltersScreen extends StatefulWidget {
  const DeckFiltersScreen({super.key});

  @override
  State<DeckFiltersScreen> createState() => _DeckFiltersScreenState();
}

class _DeckFiltersScreenState extends State<DeckFiltersScreen> {
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final candidate = context.read<AuthProvider>().candidate;
      if (candidate == null) return;
      context.read<DeckFiltersProvider>().load(candidate.id);
    });
  }

  Future<void> _toggleStrictSalary(bool enabled) async {
    final candidate = context.read<AuthProvider>().candidate;
    if (candidate == null) return;
    final ok = await context.read<DeckFiltersProvider>().setStrictSalary(
      userId: candidate.id,
      enabled: enabled,
    );
    if (ok) _changed = true;
  }

  Future<void> _unblock(BlockedCompany company) async {
    final candidate = context.read<AuthProvider>().candidate;
    if (candidate == null) return;
    final ok = await context.read<DeckFiltersProvider>().unblockCompany(
      userId: candidate.id,
      companyId: company.companyId,
    );
    if (!mounted || !ok) return;
    _changed = true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${company.companyName} volverá a aparecer en tu mazo'),
        backgroundColor: DjColors.navy,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _close() async {
    if (_changed) {
      await reloadCandidateDeck(context);
    }
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final candidate = context.watch<AuthProvider>().candidate;
    final filters = context.watch<DeckFiltersProvider>();
    final minimumSalary = candidate?.salarioMinimo;

    final strictDescription = minimumSalary == null
        ? 'Solo verás vacantes que publiquen su rango salarial completo. '
              'Configura tu salario mínimo en preferencias para filtrar también por monto.'
        : 'Solo verás vacantes con rango salarial publicado cuyo tope sea de al menos '
              '\$ ${formatThousands(minimumSalary)} COP.';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: FrostedTop(
          leading: Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Center(child: CircleBack(onTap: _close)),
          ),
          title: const Text(
            'Filtros del mazo',
            style: TextStyle(
              color: DjColors.ink,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        body: SafeArea(
          child: filters.loading && filters.blockedCompanies.isEmpty
              ? const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(DjColors.navy),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                  children: [
                    const SectionHead(
                      title: 'Controla tu mazo',
                      sub:
                          'Excluye empresas que no te interesan y filtra ofertas por salario verificado.',
                    ),
                    const SizedBox(height: 20),
                    if (filters.error != null) ...[
                      AuthErrorBanner(error: filters.error),
                      const SizedBox(height: 16),
                    ],
                    DjCard(
                      padding: const EdgeInsets.fromLTRB(18, 8, 8, 8),
                      child: Material(
                        type: MaterialType.transparency,
                        child: SwitchListTile(
                          key: const Key('switch_strict_salary'),
                          contentPadding: EdgeInsets.zero,
                          value: filters.strictSalary,
                          activeThumbColor: DjColors.navy,
                          onChanged: filters.saving
                              ? null
                              : _toggleStrictSalary,
                          title: const Text(
                            'Filtro salarial estricto',
                            style: TextStyle(
                              color: DjColors.ink,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              strictDescription,
                              style: const TextStyle(
                                color: DjColors.muted,
                                fontSize: 13,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Empresas bloqueadas',
                      style: TextStyle(
                        color: DjColors.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (filters.blockedCompanies.isEmpty)
                      const DjCard(
                        key: Key('blocked_companies_empty'),
                        child: Text(
                          'No has bloqueado ninguna empresa. Puedes hacerlo desde el detalle de cualquier vacante.',
                          style: TextStyle(
                            color: DjColors.muted,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      )
                    else
                      ...filters.blockedCompanies.map(
                        (company) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _BlockedCompanyTile(
                            company: company,
                            busy: filters.saving,
                            onUnblock: () => _unblock(company),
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

class _BlockedCompanyTile extends StatelessWidget {
  final BlockedCompany company;
  final bool busy;
  final VoidCallback onUnblock;

  const _BlockedCompanyTile({
    required this.company,
    required this.busy,
    required this.onUnblock,
  });

  @override
  Widget build(BuildContext context) {
    final blockedAt = company.blockedAt;
    return DjCard(
      key: Key('blocked_company_${company.companyId}'),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          CompanyMark(
            company: company.companyName,
            mono: company.companyMonogram,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  company.companyName,
                  style: const TextStyle(
                    color: DjColors.ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (blockedAt != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Bloqueada el ${formatShortDate(blockedAt)}',
                    style: const TextStyle(color: DjColors.muted, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
          TextButton(
            key: Key('btn_unblock_${company.companyId}'),
            onPressed: busy ? null : onUnblock,
            child: const Text('Desbloquear'),
          ),
        ],
      ),
    );
  }
}
