import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/validators.dart';
import '../../firebase_bootstrap.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/botanical_art.dart';
import 'widgets/auth_widgets.dart';

/// Écran de connexion : validation en direct, gestion du clavier et de
/// l'état de chargement, erreurs API affichées dans une bannière.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();

  bool _submitting = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _clearApiError(AuthProvider auth) {
    if (auth.error != null) {
      auth.clearError();
    }
  }

  Future<void> _submit() async {
    final AuthProvider auth = context.read<AuthProvider>();
    if (_submitting || auth.isBusy) return;

    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      HapticFeedback.heavyImpact();
      return;
    }

    setState(() => _submitting = true);
    final bool success = await auth.signIn(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    if (success) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.heavyImpact();
    }

    if (!mounted) return;
    setState(() => _submitting = false);

    // L'état d'authentification fait basculer RootGate vers MainShell. Si
    // l'écran a été ouvert par une route, on revient à la racine.
    if (success) {
      Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
    }
  }

  void _openForgotPassword(AuthProvider auth) {
    auth.clearError();
    HapticFeedback.selectionClick();
    Navigator.of(context).pushNamed(AppRoutes.forgotPassword);
  }

  void _openRegister(AuthProvider auth) {
    auth.clearError();
    HapticFeedback.selectionClick();
    Navigator.of(context).pushNamed(AppRoutes.register);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AuthProvider auth = context.watch<AuthProvider>();
    final bool busy = _submitting || auth.isBusy;
    final String? error = auth.error;

    return AuthPageLayout(
      children: <Widget>[
        Center(
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  const BotanicalArt(
                    motif: BotanicalMotif.bloom,
                    size: 112,
                    opacity: 0.55,
                  ),
                  const AppLogo(size: 82),
                ],
              ),
            )
            .animate()
            .fadeIn(duration: 450.ms)
            .scale(
              begin: const Offset(0.9, 0.9),
              end: const Offset(1, 1),
              curve: Curves.easeOutCubic,
            ),
        const SizedBox(height: AppSpacing.lg),
        Text(
              'Bon retour !',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium,
            )
            .animate()
            .fadeIn(delay: 80.ms, duration: 400.ms)
            .slideY(begin: 0.2, end: 0, curve: Curves.easeOutCubic),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Connectez-vous pour reprendre vos chasses.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        if (!FirebaseBootstrap.available) ...<Widget>[
          const SizedBox(height: AppSpacing.lg),
          const AuthInfoBanner(
            message:
                'Mode démo — Firebase non configuré. Votre compte reste sur '
                'cet appareil.',
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AppTextField(
                controller: _emailController,
                focusNode: _emailFocus,
                label: 'Adresse email',
                hint: 'vous@exemple.com',
                prefixIcon: Icons.alternate_email_rounded,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const <String>[AutofillHints.email],
                enabled: !busy,
                validator: Validators.email,
                onChanged: (_) => _clearApiError(auth),
                onSubmitted: (_) => _passwordFocus.requestFocus(),
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _passwordController,
                focusNode: _passwordFocus,
                label: 'Mot de passe',
                hint: 'Votre mot de passe',
                prefixIcon: Icons.lock_outline_rounded,
                obscureText: true,
                textInputAction: TextInputAction.done,
                autofillHints: const <String>[AutofillHints.password],
                enabled: !busy,
                validator: Validators.password,
                onChanged: (_) => _clearApiError(auth),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: busy ? null : () => _openForgotPassword(auth),
                  child: const Text('Mot de passe oublié ?'),
                ),
              ),
              if (error != null) ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                AuthErrorBanner(message: error),
              ],
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: 'Se connecter',
                icon: Icons.login_rounded,
                loading: busy,
                onPressed: busy ? null : _submit,
              ),
              const SizedBox(height: AppSpacing.lg),
              const AuthDivider(),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: 'Créer un compte',
                icon: Icons.person_add_alt_1_rounded,
                variant: AppButtonVariant.secondary,
                onPressed: busy ? null : () => _openRegister(auth),
              ),
            ],
          ),
        ).animate().fadeIn(delay: 160.ms, duration: 450.ms),
      ],
    );
  }
}
