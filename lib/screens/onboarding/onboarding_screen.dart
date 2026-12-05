import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_logo.dart';

/// Onboarding court en trois pages, affiché au premier lancement.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();

  int _index = 0;
  bool _finished = false;

  List<_OnboardingSlide> get _slides => <_OnboardingSlide>[
    _OnboardingSlide(
      title: 'Visez, photographiez',
      description:
          'Choisissez une cible, cadrez-la et capturez-la avec votre caméra. '
          'Chaque trouvaille vous rapproche de la victoire.',
      icon: Icons.photo_camera_rounded,
      badgeIcon: Icons.center_focus_strong_rounded,
      colors: <Color>[
        AppColors.seed,
        Color.lerp(AppColors.seed, AppColors.accent, 0.55)!,
      ],
    ),
    _OnboardingSlide(
      title: 'L’IA vérifie tout',
      description:
          'Vos photos sont analysées côté serveur par MobileNetV2. Aucun '
          'modèle lourd dans votre téléphone, des résultats rapides et fiables.',
      icon: Icons.memory_rounded,
      badgeIcon: Icons.auto_awesome_rounded,
      colors: <Color>[
        Color.lerp(AppColors.accent, AppColors.seed, 0.25)!,
        AppColors.seed,
      ],
    ),
    _OnboardingSlide(
      title: 'Cumulez les points',
      description:
          'Gagnez des points selon votre rapidité, grimpez au classement et '
          'défiez vos amis dans des chasses toujours renouvelées.',
      icon: Icons.emoji_events_rounded,
      badgeIcon: Icons.groups_rounded,
      colors: <Color>[
        AppColors.seed,
        Color.lerp(AppColors.seed, AppColors.success, 0.45)!,
      ],
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _isLast => _index >= _slides.length - 1;

  void _onPageChanged(int index) {
    HapticFeedback.selectionClick();
    setState(() => _index = index);
  }

  void _next() {
    if (_isLast) {
      _finish();
      return;
    }
    HapticFeedback.lightImpact();
    _controller.nextPage(
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    HapticFeedback.mediumImpact();
    widget.onFinished();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Column(
            children: <Widget>[
              Row(
                children: <Widget>[
                  const AppLogo(size: 32),
                  const SizedBox(width: AppSpacing.sm),
                  Text('ChassIA', style: theme.textTheme.titleMedium),
                  const Spacer(),
                  if (!_isLast)
                    TextButton(onPressed: _finish, child: const Text('Passer'))
                  else
                    const SizedBox(height: AppSpacing.xxl),
                ],
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _slides.length,
                  onPageChanged: _onPageChanged,
                  itemBuilder: (BuildContext context, int index) {
                    return _OnboardingSlideView(slide: _slides[index]);
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _PageDots(count: _slides.length, index: _index),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: _isLast ? 'Commencer' : 'Suivant',
                icon: _isLast
                    ? Icons.rocket_launch_rounded
                    : Icons.arrow_forward_rounded,
                onPressed: _next,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Photographie. Découvre. Gagne.',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Contenu d'une page : illustration, titre et description.
class _OnboardingSlideView extends StatelessWidget {
  const _OnboardingSlideView({required this.slide});

  final _OnboardingSlide slide;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double sizeByWidth = constraints.maxWidth * 0.72;
        final double sizeByHeight = constraints.maxHeight * 0.44;
        double illustration = sizeByWidth < sizeByHeight
            ? sizeByWidth
            : sizeByHeight;
        if (illustration < 140) illustration = 140;
        if (illustration > 300) illustration = 300;

        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Column(
            children: <Widget>[
              _OnboardingIllustration(slide: slide, size: illustration),
              const SizedBox(height: AppSpacing.xl),
              Text(
                slide.title,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineLarge,
              ),
              const SizedBox(height: AppSpacing.md),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Text(
                  slide.description,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Illustration abstraite : dégradé, anneaux et icônes de la marque.
class _OnboardingIllustration extends StatelessWidget {
  const _OnboardingIllustration({required this.slide, required this.size});

  final _OnboardingSlide slide;
  final double size;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final double inner = size * 0.76;
    final double core = size * 0.52;

    return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: slide.colors,
                  ),
                ),
              ),
              Container(
                width: inner,
                height: inner,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.onDark.withValues(alpha: 0.18),
                  ),
                ),
              ),
              Container(
                width: core,
                height: core,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.onDark.withValues(alpha: 0.12),
                ),
              ),
              Icon(slide.icon, size: size * 0.32, color: AppColors.onDark),
              Positioned(
                right: size * 0.02,
                bottom: size * 0.08,
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: AppRadius.mdAll,
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Icon(
                    slide.badgeIcon,
                    size: size * 0.15,
                    color: scheme.primary,
                  ),
                ),
              ),
            ],
          ),
        )
        .animate()
        .fadeIn(duration: 450.ms)
        .scale(
          begin: const Offset(0.94, 0.94),
          end: const Offset(1, 1),
          curve: Curves.easeOutCubic,
        );
  }
}

/// Indicateur de progression animé.
class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Semantics(
      label: 'Page ${index + 1} sur $count',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List<Widget>.generate(count, (int i) {
          final bool active = i == index;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            width: active ? AppSpacing.lg : AppSpacing.sm,
            height: AppSpacing.sm,
            decoration: BoxDecoration(
              color: active ? scheme.primary : scheme.outlineVariant,
              borderRadius: AppRadius.pillAll,
            ),
          );
        }),
      ),
    );
  }
}

/// Données d'une page d'onboarding.
class _OnboardingSlide {
  const _OnboardingSlide({
    required this.title,
    required this.description,
    required this.icon,
    required this.badgeIcon,
    required this.colors,
  });

  final String title;
  final String description;
  final IconData icon;
  final IconData badgeIcon;
  final List<Color> colors;
}
