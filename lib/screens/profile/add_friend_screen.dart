import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../providers/auth_provider.dart';
import '../../providers/leaderboard_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_text_field.dart';
import 'widgets/add_friend_success_card.dart';

/// Ajout d'un ami à partir de son code à six caractères.
class AddFriendScreen extends StatefulWidget {
  const AddFriendScreen({super.key});

  @override
  State<AddFriendScreen> createState() => _AddFriendScreenState();
}

class _AddFriendScreenState extends State<AddFriendScreen> {
  static final RegExp _invalidCharacters = RegExp(r'[^A-Z0-9]');
  static final RegExp _validCode = RegExp(r'^[A-Z0-9]{6}$');

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _codeController = TextEditingController();
  final FocusNode _codeFocus = FocusNode();
  final ConfettiController _confetti = ConfettiController(
    duration: const Duration(seconds: 2),
  );

  bool _isSubmitting = false;
  bool _success = false;
  bool _addedAny = false;
  bool _autovalidate = false;
  String? _error;
  String _lastAddedCode = '';

  @override
  void dispose() {
    _codeController.dispose();
    _codeFocus.dispose();
    _confetti.dispose();
    super.dispose();
  }

  void _onCodeChanged(String value) {
    final String filtered = value.toUpperCase().replaceAll(
      _invalidCharacters,
      '',
    );
    final String limited = filtered.length > 6
        ? filtered.substring(0, 6)
        : filtered;

    if (limited != value) {
      _codeController.value = TextEditingValue(
        text: limited,
        selection: TextSelection.collapsed(offset: limited.length),
      );
    }
    if (_error != null) {
      setState(() => _error = null);
    }
  }

  String? _validateCode(String? value) {
    final String code = (value ?? '').trim().toUpperCase();
    if (code.isEmpty) {
      return 'Saisis le code ami.';
    }
    if (code.length != 6) {
      return 'Le code ami contient exactement 6 caractères.';
    }
    if (!_validCode.hasMatch(code)) {
      return 'Le code ami ne contient que des lettres et des chiffres.';
    }
    return null;
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    FocusScope.of(context).unfocus();
    setState(() => _autovalidate = true);
    if (!(_formKey.currentState?.validate() ?? false)) {
      HapticFeedback.lightImpact();
      return;
    }

    final String code = _codeController.text.trim().toUpperCase();
    final String myCode =
        context.read<AuthProvider>().user?.friendCode.toUpperCase() ?? '';
    if (myCode.isNotEmpty && myCode == code) {
      HapticFeedback.heavyImpact();
      setState(() => _error = 'C’est ton propre code ami.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    HapticFeedback.lightImpact();

    final LeaderboardProvider provider = context.read<LeaderboardProvider>();
    final bool added = await provider.addFriend(code);
    if (!mounted) return;

    if (added) {
      _confetti.play();
      HapticFeedback.mediumImpact();
      setState(() {
        _isSubmitting = false;
        _success = true;
        _addedAny = true;
        _lastAddedCode = code;
        _error = null;
      });
      _codeController.clear();
    } else {
      HapticFeedback.heavyImpact();
      setState(() {
        _isSubmitting = false;
        _error = provider.friendError ?? 'Impossible d’ajouter cet ami.';
      });
    }
  }

  void _addAnother() {
    HapticFeedback.selectionClick();
    _codeController.clear();
    setState(() {
      _success = false;
      _error = null;
      _autovalidate = false;
      _lastAddedCode = '';
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _codeFocus.requestFocus();
    });
  }

  void _finish() {
    HapticFeedback.lightImpact();
    Navigator.of(context).pop(_addedAny);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return PopScope<bool>(
      canPop: !_addedAny,
      onPopInvokedWithResult: (bool didPop, bool? result) {
        if (!didPop && _addedAny && mounted) {
          Navigator.of(context).pop(true);
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Ajouter un ami')),
        body: Stack(
          children: <Widget>[
            ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.sm,
                AppSpacing.screenHorizontal,
                AppSpacing.lg,
              ),
              children: <Widget>[
                Center(
                  child: Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.group_add_rounded,
                      size: 38,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ).animate().scale(
                  begin: const Offset(0.85, 0.85),
                  curve: Curves.easeOutBack,
                  duration: const Duration(milliseconds: 400),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Agrandis ton cercle',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Demande à un ami son code à 6 caractères pour comparer vos '
                  'scores dans l’onglet Amis du classement.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 320),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder:
                      (Widget child, Animation<double> animation) {
                        return FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.04),
                              end: Offset.zero,
                            ).animate(animation),
                            child: child,
                          ),
                        );
                      },
                  child: _success
                      ? AddFriendSuccessCard(
                          key: const ValueKey<String>('success'),
                          code: _lastAddedCode,
                          onAddAnother: _addAnother,
                          onFinish: _finish,
                        )
                      : _buildForm(theme, scheme),
                ),
                const SizedBox(height: AppSpacing.lg),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: AppRadius.mdAll,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(
                        Icons.lightbulb_outline_rounded,
                        size: 20,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'Ton code ami personnel se trouve dans l’onglet '
                          'Profil : partage-le à ton tour.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            IgnorePointer(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConfettiWidget(
                  confettiController: _confetti,
                  blastDirectionality: BlastDirectionality.explosive,
                  numberOfParticles: 24,
                  emissionFrequency: 0.05,
                  minBlastForce: 8,
                  maxBlastForce: 26,
                  gravity: 0.22,
                  colors: <Color>[
                    scheme.primary,
                    scheme.secondary,
                    AppColors.success,
                    AppColors.warning,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm(ThemeData theme, ColorScheme scheme) {
    return AppCard(
      key: const ValueKey<String>('form'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Form(
        key: _formKey,
        autovalidateMode: _autovalidate
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Code ami', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              '6 caractères, lettres et chiffres.',
              style: theme.textTheme.labelMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: scheme.errorContainer,
                  borderRadius: AppRadius.mdAll,
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.error_outline_rounded,
                      size: 20,
                      color: scheme.onErrorContainer,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        _error!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(duration: const Duration(milliseconds: 220)),
            ],
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _codeController,
              focusNode: _codeFocus,
              label: 'Code ami',
              hint: 'Ex. K7M2QX',
              prefixIcon: Icons.vpn_key_outlined,
              textInputAction: TextInputAction.done,
              enabled: !_isSubmitting,
              onChanged: _onCodeChanged,
              onSubmitted: (String value) => _submit(),
              validator: _validateCode,
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: 'Ajouter cet ami',
              icon: Icons.person_add_alt_1_rounded,
              loading: _isSubmitting,
              onPressed: _isSubmitting ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}
