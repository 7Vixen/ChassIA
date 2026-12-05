import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/validators.dart';
import '../../firebase_bootstrap.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import 'widgets/auth_widgets.dart';

/// Écran de réinitialisation du mot de passe, avec confirmation animée.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final FocusNode _emailFocus = FocusNode();
  final ConfettiController _confettiController = ConfettiController(
    duration: const Duration(milliseconds: 1100),
  );

  bool _sending = false;
  bool _sent = false;
  String _sentEmail = '';

  @override
  void dispose() {
    _emailController.dispose();
    _emailFocus.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final AuthProvider auth = context.read<AuthProvider>();
    if (_sending) return;

    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      HapticFeedback.heavyImpact();
      return;
    }

    setState(() => _sending = true);
    final String email = _emailController.text.trim();
    final bool success = await auth.sendPasswordReset(email);

    if (!mounted) return;
    setState(() {
      _sending = false;
      _sent = success;
      if (success) {
        _sentEmail = email;
      }
    });

    if (success) {
      HapticFeedback.mediumImpact();
      _confettiController.play();
    } else {
      HapticFeedback.heavyImpact();
    }
  }

  void _backToLogin() {
    HapticFeedback.selectionClick();
    Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
  }

  void _clearApiError(AuthProvider auth) {
    if (auth.error != null) {
      auth.clearError();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AuthProvider auth = context.watch<AuthProvider>();

    if (_sent) {
      return Stack(
        children: <Widget>[
          _buildSuccess(context),
          Positioned.fill(
            child: IgnorePointer(
              child: ConfettiWidget(
                confettiController: _confettiController,
                blastDirectionality: BlastDirectionality.explosive,
                numberOfParticles: 18,
                emissionFrequency: 0.05,
                gravity: 0.18,
                colors: <Color>[
                  Theme.of(context).colorScheme.primary,
                  Theme.of(context).colorScheme.secondary,
                  AppColors.success,
                  AppColors.warning,
                ],
              ),
            ),
          ),
        ],
      );
    }

    return _buildForm(context, auth);
  }

  Widget _buildSuccess(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool demoMode = !FirebaseBootstrap.available;

    return AuthPageLayout(
      showBack: true,
      onBack: _backToLogin,
      children: <Widget>[
        Center(
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.mark_email_read_rounded,
                  color: AppColors.success,
                  size: 36,
                ),
              ),
            )
            .animate()
            .fadeIn(duration: 350.ms)
            .scale(
              begin: const Offset(0.75, 0.75),
              end: const Offset(1, 1),
              curve: Curves.easeOutBack,
            ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          demoMode ? 'Compte retrouvé !' : 'Email envoyé !',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium,
        ).animate().fadeIn(delay: 100.ms, duration: 350.ms),
        const SizedBox(height: AppSpacing.sm),
        Text(
          demoMode
              ? 'Aucun email n’est envoyé en mode démo. Reconnectez-vous avec '
                    'le mot de passe choisi lors de l’inscription sur cet '
                    'appareil.'
              : 'Si un compte existe pour $_sentEmail, vous recevrez un lien '
                    'de réinitialisation. Pensez à vérifier vos courriers '
                    'indésirables.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ).animate().fadeIn(delay: 160.ms, duration: 350.ms),
        const SizedBox(height: AppSpacing.xl),
        AppButton(
          label: 'Retour à la connexion',
          icon: Icons.arrow_back_rounded,
          onPressed: _backToLogin,
        ).animate().fadeIn(delay: 220.ms, duration: 350.ms),
        const SizedBox(height: AppSpacing.md),
        if (!demoMode)
          TextButton(
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() => _sent = false);
            },
            child: const Text('Renvoyer l’email'),
          ),
      ],
    );
  }

  Widget _buildForm(BuildContext context, AuthProvider auth) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool busy = _sending;
    final bool demoMode = !FirebaseBootstrap.available;
    final String? error = auth.error;

    return AuthPageLayout(
      showBack: true,
      children: <Widget>[
        Center(
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.lock_reset_rounded,
              color: scheme.onPrimaryContainer,
              size: 32,
            ),
          ),
        ).animate().fadeIn(duration: 350.ms),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Mot de passe oublié ?',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          demoMode
              ? 'Indiquez l’adresse email de votre compte de démonstration '
                    'pour vérifier qu’il existe sur cet appareil.'
              : 'Indiquez l’adresse email de votre compte. Vous recevrez les '
                    'instructions pour choisir un nouveau mot de passe.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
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
                textInputAction: TextInputAction.done,
                autofillHints: const <String>[AutofillHints.email],
                enabled: !busy,
                validator: Validators.email,
                onChanged: (_) => _clearApiError(auth),
                onSubmitted: (_) => _send(),
              ),
              if (error != null) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                AuthErrorBanner(message: error),
              ],
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: 'Envoyer le lien',
                icon: Icons.send_rounded,
                loading: busy,
                onPressed: busy ? null : _send,
              ),
            ],
          ),
        ).animate().fadeIn(delay: 100.ms, duration: 400.ms),
        const SizedBox(height: AppSpacing.md),
        Text(
          demoMode
              ? 'En mode démo, aucun email n’est envoyé : vos comptes restent '
                    'sur cet appareil.'
              : 'Si un compte existe pour cette adresse, vous recevrez un '
                    'email de réinitialisation.',
          textAlign: TextAlign.center,
          style: theme.textTheme.labelMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
