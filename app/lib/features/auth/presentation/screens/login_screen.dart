import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/presentation/theme.dart';
import '../../../../core/presentation/widgets/common.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_error_banner.dart';
import '../widgets/auth_password_field.dart';
import '../widgets/auth_primary_button.dart';
import '../widgets/auth_text_field.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  AuthProvider? _auth;
  bool _awaitingGoogle = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.read<AuthProvider>();
    if (_auth != auth) {
      _auth?.removeListener(_onAuthChanged);
      _auth = auth;
      auth.addListener(_onAuthChanged);
    }
  }

  @override
  void dispose() {
    _auth?.removeListener(_onAuthChanged);
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// The Google session arrives asynchronously through the deep link, so the
  /// screen reacts to the provider instead of awaiting the button.
  void _onAuthChanged() {
    final auth = _auth;
    if (!_awaitingGoogle || auth == null || auth.loading || !mounted) return;
    if (auth.isAuthenticated) {
      _awaitingGoogle = false;
      Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
    } else if (auth.pendingGoogleSignup != null) {
      _awaitingGoogle = false;
      Navigator.pushNamed(context, '/register/google');
    }
  }

  Future<void> _continueWithGoogle() async {
    _awaitingGoogle = true;
    final ok = await context.read<AuthProvider>().signInWithGoogle();
    if (!ok) _awaitingGoogle = false;
  }

  Future<void> _submit() async {
    final auth = context.read<AuthProvider>();
    auth.clearError();
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final ok = await auth.signIn(
      _emailController.text.trim(),
      _passwordController.text,
    );
    if (!mounted || !ok) return;
    Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: OwlBadge(size: 72)),
                const SizedBox(height: 20),
                const Text(
                  'Te damos la bienvenida a DreamJob',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: DjColors.ink,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Inicia sesión con tu correo y contraseña para continuar.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: DjColors.muted,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 28),
                DjCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (auth.error != null) ...[
                        AuthErrorBanner(error: auth.error),
                        const SizedBox(height: 16),
                      ],
                      AuthTextField(
                        label: 'Correo electrónico',
                        hint: 'nombre@correo.com',
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        prefixIcon: Icons.mail_outline,
                        validator: Validators.email,
                      ),
                      const SizedBox(height: 16),
                      AuthPasswordField(
                        label: 'Contraseña',
                        hint: 'Ingresa tu contraseña',
                        controller: _passwordController,
                        textInputAction: TextInputAction.done,
                        validator: Validators.required,
                        onFieldSubmitted: (_) => _submit(),
                      ),
                      const SizedBox(height: 24),
                      AuthPrimaryButton(
                        label: 'Iniciar sesión',
                        loading: auth.loading,
                        onPressed: _submit,
                      ),
                      const SizedBox(height: 16),
                      const Row(
                        children: [
                          Expanded(child: Divider(color: DjColors.line)),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              'o',
                              style: TextStyle(color: DjColors.muted),
                            ),
                          ),
                          Expanded(child: Divider(color: DjColors.line)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 52,
                        child: OutlinedButton.icon(
                          key: const Key('btn_google_sign_in'),
                          onPressed: auth.loading ? null : _continueWithGoogle,
                          icon: const Text(
                            'G',
                            style: TextStyle(
                              color: DjColors.blue,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          label: const Text('Continuar con Google'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: DjColors.ink,
                            side: const BorderSide(color: DjColors.line),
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
                const SizedBox(height: 20),
                Center(
                  child: TextButton(
                    onPressed:
                        auth.loading
                            ? null
                            : () {
                              auth.clearError();
                              Navigator.pushNamed(context, '/register');
                            },
                    child: const Text(
                      '¿No tienes cuenta? Crear cuenta',
                      style: TextStyle(
                        color: DjColors.blue,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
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
