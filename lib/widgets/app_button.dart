import 'package:flutter/material.dart';

import '../core/theme/app_spacing.dart';

enum AppButtonVariant { primary, secondary, ghost, danger }

/// Bouton du design system, façon étiquette papier vintage, avec état de
/// chargement et léger enfoncement au toucher.
class AppButton extends StatefulWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.loading = false,
    this.expanded = true,
    this.variant = AppButtonVariant.primary,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool expanded;
  final AppButtonVariant variant;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool disabled = widget.onPressed == null || widget.loading;

    final Widget content = widget.loading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: _foregroundColor(scheme),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (widget.icon != null) ...<Widget>[
                Icon(widget.icon, size: 20),
                const SizedBox(width: AppSpacing.sm),
              ],
              Text(widget.label),
            ],
          );

    final Widget button = switch (widget.variant) {
      AppButtonVariant.primary => FilledButton(
        onPressed: disabled ? null : widget.onPressed,
        child: content,
      ),
      AppButtonVariant.secondary => OutlinedButton(
        onPressed: disabled ? null : widget.onPressed,
        child: content,
      ),
      AppButtonVariant.ghost => TextButton(
        onPressed: disabled ? null : widget.onPressed,
        child: content,
      ),
      AppButtonVariant.danger => FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.error,
          foregroundColor: scheme.onError,
        ),
        onPressed: disabled ? null : widget.onPressed,
        child: content,
      ),
    };

    final Widget animated = AnimatedScale(
      scale: _pressed && !disabled ? 0.975 : 1,
      duration: const Duration(milliseconds: 90),
      curve: Curves.easeOut,
      child: button,
    );

    final Widget wrapped = Listener(
      onPointerDown: (_) {
        if (!disabled) setState(() => _pressed = true);
      },
      onPointerUp: (_) {
        if (_pressed) setState(() => _pressed = false);
      },
      onPointerCancel: (_) {
        if (_pressed) setState(() => _pressed = false);
      },
      child: animated,
    );

    if (!widget.expanded) return wrapped;
    return SizedBox(width: double.infinity, child: wrapped);
  }

  Color _foregroundColor(ColorScheme scheme) {
    return switch (widget.variant) {
      AppButtonVariant.primary => scheme.onPrimary,
      AppButtonVariant.secondary || AppButtonVariant.ghost => scheme.secondary,
      AppButtonVariant.danger => scheme.onError,
    };
  }
}
