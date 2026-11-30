import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/widgets/auth_error_banner.dart';
import '../../../../core/utils/date_helpers.dart';
import '../../../../core/presentation/theme.dart';
import '../../../../core/presentation/widgets/common.dart';
import '../../domain/entities/verification_email.dart';
import '../providers/verification_codes_provider.dart';

/// Reads verification codes from the candidate's Gmail so they can finish
/// external application processes without leaving DreamJob (#51).
class VerificationCodesScreen extends StatefulWidget {
  const VerificationCodesScreen({super.key});

  @override
  State<VerificationCodesScreen> createState() =>
      _VerificationCodesScreenState();
}

class _VerificationCodesScreenState extends State<VerificationCodesScreen> {
  String? _loadedToken;
  bool _firstLoadDone = false;

  void _loadIfTokenChanged(String? token) {
    if (_firstLoadDone && token == _loadedToken) return;
    _firstLoadDone = true;
    _loadedToken = token;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<VerificationCodesProvider>().load(token);
    });
  }

  Future<void> _copy(VerificationEmail email) async {
    await Clipboard.setData(ClipboardData(text: email.code));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Código ${email.code} copiado'),
        backgroundColor: DjColors.navy,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final codes = context.watch<VerificationCodesProvider>();
    _loadIfTokenChanged(auth.googleAccessToken);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: FrostedTop(
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Center(child: CircleBack(onTap: () => Navigator.pop(context))),
        ),
        title: const Text(
          'Códigos de verificación',
          style: TextStyle(
            color: DjColors.ink,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          if (!codes.needsGoogleConnection)
            IconButton(
              key: const Key('btn_refresh_codes'),
              tooltip: 'Buscar códigos nuevos',
              icon: const Icon(Icons.refresh, color: DjColors.ink, size: 20),
              onPressed:
                  codes.loading ? null : () => codes.load(auth.googleAccessToken),
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          children: [
            const SectionHead(
              title: 'Tus códigos en un solo lugar',
              sub:
                  'Leemos tu Gmail (solo lectura) para encontrar los códigos que te envían los portales de empleo durante una postulación.',
            ),
            const SizedBox(height: 20),
            if (auth.error != null) ...[
              AuthErrorBanner(error: auth.error),
              const SizedBox(height: 16),
            ],
            if (codes.error != null) ...[
              AuthErrorBanner(error: codes.error),
              const SizedBox(height: 16),
            ],
            if (codes.needsGoogleConnection)
              _ConnectGoogleCard(onConnect: auth.connectGoogleAccount)
            else if (codes.loading && codes.codes.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 60),
                child: Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(DjColors.navy),
                  ),
                ),
              )
            else if (codes.codes.isEmpty)
              const DjCard(
                key: Key('verification_codes_empty'),
                child: Text(
                  'No encontramos códigos de verificación en las últimas 24 horas.',
                  style: TextStyle(color: DjColors.muted, fontSize: 14),
                ),
              )
            else
              ...codes.codes.map(
                (email) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _CodeCard(email: email, onCopy: () => _copy(email)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ConnectGoogleCard extends StatelessWidget {
  final Future<bool> Function() onConnect;

  const _ConnectGoogleCard({required this.onConnect});

  @override
  Widget build(BuildContext context) {
    return DjCard(
      key: const Key('connect_google_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.mark_email_unread_outlined,
              size: 40, color: DjColors.navy),
          const SizedBox(height: 12),
          const Text(
            'Conecta tu cuenta de Google',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: DjColors.ink,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Te pediremos permiso de solo lectura sobre Gmail. Nunca enviamos ni borramos correos.',
            textAlign: TextAlign.center,
            style: TextStyle(color: DjColors.muted, fontSize: 13, height: 1.4),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('btn_connect_google'),
            onPressed: onConnect,
            icon: const Icon(Icons.link, size: 18),
            label: const Text('Conectar con Google'),
            style: FilledButton.styleFrom(
              backgroundColor: DjColors.navy,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CodeCard extends StatelessWidget {
  final VerificationEmail email;
  final VoidCallback onCopy;

  const _CodeCard({required this.email, required this.onCopy});

  @override
  Widget build(BuildContext context) {
    final receivedAt = email.receivedAt;
    return DjCard(
      key: Key('verification_code_${email.id}'),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  email.sender,
                  style: const TextStyle(
                    color: DjColors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  email.subject,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: DjColors.ink, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Text(
                  email.code,
                  style: const TextStyle(
                    color: DjColors.navy,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 4,
                  ),
                ),
                if (receivedAt != null)
                  Text(
                    'Recibido el ${formatShortDateTime(receivedAt)}',
                    style: const TextStyle(color: DjColors.muted, fontSize: 12),
                  ),
              ],
            ),
          ),
          IconButton(
            key: Key('btn_copy_code_${email.id}'),
            tooltip: 'Copiar código',
            onPressed: onCopy,
            icon: const Icon(Icons.copy, color: DjColors.navy),
          ),
        ],
      ),
    );
  }
}
