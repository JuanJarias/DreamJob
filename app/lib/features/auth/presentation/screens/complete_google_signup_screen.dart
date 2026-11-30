import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/utils/date_helpers.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/presentation/theme.dart';
import '../../../../core/presentation/widgets/common.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_error_banner.dart';
import '../widgets/auth_primary_button.dart';
import '../widgets/auth_text_field.dart';

/// Second step of the Google sign-up: Google gives name and email, DreamJob
/// still needs the mandatory candidate fields (#51).
class CompleteGoogleSignupScreen extends StatefulWidget {
  const CompleteGoogleSignupScreen({super.key});

  @override
  State<CompleteGoogleSignupScreen> createState() =>
      _CompleteGoogleSignupScreenState();
}

class _CompleteGoogleSignupScreenState
    extends State<CompleteGoogleSignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _cityController = TextEditingController();
  final _birthDateController = TextEditingController();
  final _summaryController = TextEditingController();
  DateTime? _birthDate;

  @override
  void dispose() {
    _cityController.dispose();
    _birthDateController.dispose();
    _summaryController.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 21, now.month, now.day),
      firstDate: DateTime(1940),
      lastDate: now,
      helpText: 'Selecciona tu fecha de nacimiento',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );
    if (picked != null) {
      setState(() {
        _birthDate = picked;
        _birthDateController.text = formatIsoDate(picked);
      });
    }
  }

  Future<void> _submit() async {
    final auth = context.read<AuthProvider>();
    auth.clearError();
    if (!_formKey.currentState!.validate()) return;

    final ok = await auth.completeGoogleSignup(
      ciudad: _cityController.text,
      fechaNacimiento:
          _birthDate ?? DateTime.parse(_birthDateController.text.trim()),
      resumenPerfil: _summaryController.text,
    );
    if (!mounted || !ok) return;
    Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
  }

  Future<void> _cancel() async {
    await context.read<AuthProvider>().cancelGoogleSignup();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final draft = auth.pendingGoogleSignup;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: FrostedTop(
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Center(child: CircleBack(onTap: _cancel)),
        ),
        title: const Text(
          'Completa tu registro',
          style: TextStyle(
            color: DjColors.ink,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionHead(
                  title: 'Ya casi terminas',
                  sub:
                      'Conectamos tu cuenta de Google. Completa estos datos para crear tu perfil de candidato.',
                ),
                const SizedBox(height: 20),
                if (draft != null) ...[
                  DjCard(
                    child: Row(
                      children: [
                        const Icon(
                          Icons.verified_user_outlined,
                          color: DjColors.green,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                draft.nombre,
                                style: const TextStyle(
                                  color: DjColors.ink,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                draft.email,
                                style: const TextStyle(
                                  color: DjColors.muted,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                DjCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (auth.error != null) ...[
                        AuthErrorBanner(error: auth.error),
                        const SizedBox(height: 16),
                      ],
                      AuthTextField(
                        label: 'Ciudad',
                        hint: 'Ej. Cali',
                        controller: _cityController,
                        prefixIcon: Icons.location_on_outlined,
                        validator: Validators.required,
                      ),
                      const SizedBox(height: 16),
                      AuthTextField(
                        label: 'Fecha de nacimiento',
                        hint: 'AAAA-MM-DD',
                        controller: _birthDateController,
                        readOnly: true,
                        onTap: _pickBirthDate,
                        prefixIcon: Icons.calendar_today_outlined,
                        validator: Validators.date,
                      ),
                      const SizedBox(height: 16),
                      AuthTextField(
                        label: 'Resumen de perfil (opcional)',
                        hint:
                            'Cuéntanos brevemente sobre ti (máx. 280 caracteres)',
                        controller: _summaryController,
                        maxLines: 3,
                        maxLength: 280,
                        textInputAction: TextInputAction.done,
                      ),
                      const SizedBox(height: 20),
                      AuthPrimaryButton(
                        label: 'Crear cuenta de candidato',
                        loading: auth.loading,
                        onPressed: draft == null ? null : _submit,
                      ),
                    ],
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
