import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import 'widgets/auth_widgets.dart';

/// Écran d'inscription : identité, pseudo unique et mot de passe confirmé.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  final FocusNode _firstNameFocus = FocusNode();
  final FocusNode _lastNameFocus = FocusNode();
  final FocusNode _usernameFocus = FocusNode();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _confirmFocus = FocusNode();

  bool _submitting = false;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _firstNameFocus.dispose();
    _lastNameFocus.dispose();
    _usernameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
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
    final bool success = await auth.signUp(
      firstName: _firstNameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      username: _usernameController.text.trim(),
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

    if (success) {
      // RootGate observe AuthProvider : il affichera MainShell. On referme
      // la route d'inscription pour revenir à la racine.
      Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
    }
  }

  Widget _buildNameFields(bool enabled, AuthProvider auth) {
    final Widget firstName = AppTextField(
      controller: _firstNameController,
      focusNode: _firstNameFocus,
      label: 'Prénom',
      hint: 'Amina',
      prefixIcon: Icons.badge_outlined,
      textInputAction: TextInputAction.next,
      autofillHints: const <String>[AutofillHints.givenName],
      enabled: enabled,
      validator: (String? value) =>
          Validators.required(value, label: 'Le prénom'),
      onChanged: (_) => _clearApiError(auth),
      onSubmitted: (_) => _lastNameFocus.requestFocus(),
    );

    final Widget lastName = AppTextField(
      controller: _lastNameController,
      focusNode: _lastNameFocus,
      label: 'Nom',
      hint: 'Benali',
      prefixIcon: Icons.person_outline_rounded,
      textInputAction: TextInputAction.next,
      autofillHints: const <String>[AutofillHints.familyName],
      enabled: enabled,
      validator: (String? value) => Validators.required(value, label: 'Le nom'),
      onChanged: (_) => _clearApiError(auth),
      onSubmitted: (_) => _usernameFocus.requestFocus(),
    );

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (constraints.maxWidth >= 420) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(child: firstName),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: lastName),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            firstName,
            const SizedBox(height: AppSpacing.md),
            lastName,
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AuthProvider auth = context.watch<AuthProvider>();
    final bool busy = _submitting || auth.isBusy;
    final String? error = auth.error;

    return AuthPageLayout(
      showBack: true,
      children: <Widget>[
        Text(
          'Créez votre compte',
          style: theme.textTheme.headlineMedium,
        ).animate().fadeIn(duration: 350.ms),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Quelques informations et c’est parti pour la chasse.',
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
              _buildNameFields(!busy, auth),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _usernameController,
                focusNode: _usernameFocus,
                label: 'Pseudo',
                hint: 'amina_chasse',
                prefixIcon: Icons.alternate_email_rounded,
                textInputAction: TextInputAction.next,
                autofillHints: const <String>[AutofillHints.newUsername],
                enabled: !busy,
                validator: Validators.username,
                onChanged: (_) => _clearApiError(auth),
                onSubmitted: (_) => _emailFocus.requestFocus(),
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _emailController,
                focusNode: _emailFocus,
                label: 'Adresse email',
                hint: 'vous@exemple.com',
                prefixIcon: Icons.mail_outline_rounded,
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
                hint: '6 caractères minimum',
                prefixIcon: Icons.lock_outline_rounded,
                obscureText: true,
                textInputAction: TextInputAction.next,
                autofillHints: const <String>[AutofillHints.newPassword],
                enabled: !busy,
                validator: Validators.password,
                onChanged: (_) => _clearApiError(auth),
                onSubmitted: (_) => _confirmFocus.requestFocus(),
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _confirmController,
                focusNode: _confirmFocus,
                label: 'Confirmation du mot de passe',
                hint: 'Retapez votre mot de passe',
                prefixIcon: Icons.lock_reset_rounded,
                obscureText: true,
                textInputAction: TextInputAction.done,
                enabled: !busy,
                validator: (String? value) =>
                    Validators.confirmPassword(value, _passwordController.text),
                onChanged: (_) => _clearApiError(auth),
                onSubmitted: (_) => _submit(),
              ),
              if (error != null) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                AuthErrorBanner(message: error),
              ],
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: 'Créer mon compte',
                icon: Icons.how_to_reg_rounded,
                loading: busy,
                onPressed: busy ? null : _submit,
              ),
              const SizedBox(height: AppSpacing.lg),
              const AuthDivider(),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: 'J’ai déjà un compte',
                icon: Icons.arrow_back_rounded,
                variant: AppButtonVariant.secondary,
                onPressed: busy
                    ? null
                    : () => Navigator.of(context)
                          .popUntil((Route<dynamic> route) => route.isFirst),
              ),
            ],
          ),
        ).animate().fadeIn(delay: 100.ms, duration: 450.ms),
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }
}
