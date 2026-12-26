import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// Thèmes Material 3 « journal botanique vintage » — clair et sombre.
///
/// Le fond papier (couleur + grain) est peint par le `builder` de
/// `MaterialApp` (`PaperBackdrop`) : les `Scaffold` sont donc transparents.
abstract final class AppTheme {
  static ThemeData get light => _build(brightness: Brightness.light);

  static ThemeData get dark => _build(brightness: Brightness.dark);

  static ColorScheme _scheme(Brightness brightness) {
    if (brightness == Brightness.light) {
      return const ColorScheme.light(
        primary: AppColors.pink,
        onPrimary: AppColors.ink,
        primaryContainer: AppColors.blush,
        onPrimaryContainer: AppColors.darkBrown,
        secondary: AppColors.sage,
        onSecondary: AppColors.deepForest,
        secondaryContainer: AppColors.lightSage,
        onSecondaryContainer: AppColors.deepForest,
        tertiary: AppColors.deepPink,
        onTertiary: AppColors.paperCard,
        tertiaryContainer: AppColors.palePink,
        onTertiaryContainer: AppColors.darkBrown,
        error: AppColors.error,
        onError: AppColors.paperCard,
        errorContainer: Color(0xFFF6DCDC),
        onErrorContainer: Color(0xFF6B2E31),
        surface: AppColors.paperCard,
        onSurface: AppColors.ink,
        onSurfaceVariant: AppColors.muted,
        surfaceContainerLowest: AppColors.paperCard,
        surfaceContainerLow: Color(0xFFF3EBDD),
        surfaceContainer: AppColors.paper,
        surfaceContainerHigh: Color(0xFFF0E8DB),
        surfaceContainerHighest: AppColors.paperSecondary,
        outline: AppColors.paperBorder,
        outlineVariant: AppColors.divider,
        inverseSurface: AppColors.darkBrown,
        onInverseSurface: AppColors.paperCard,
        inversePrimary: AppColors.pink,
        shadow: Color(0xFF493B32),
        scrim: Color(0xFF302C2A),
      );
    }
    return const ColorScheme.dark(
      primary: AppColors.pink,
      onPrimary: AppColors.ink,
      primaryContainer: Color(0xFF5A3B47),
      onPrimaryContainer: AppColors.blush,
      secondary: AppColors.sage,
      onSecondary: Color(0xFF1F2A1F),
      secondaryContainer: Color(0xFF3A4A3A),
      onSecondaryContainer: AppColors.lightSage,
      tertiary: Color(0xFFE08FA9),
      onTertiary: AppColors.ink,
      tertiaryContainer: Color(0xFF4B2E3A),
      onTertiaryContainer: AppColors.blush,
      error: Color(0xFFE08A8E),
      onError: Color(0xFF2E1617),
      errorContainer: Color(0xFF5A2E31),
      onErrorContainer: Color(0xFFF6DCDC),
      surface: AppColors.nightSurface,
      onSurface: AppColors.nightInk,
      onSurfaceVariant: AppColors.nightMuted,
      surfaceContainerLowest: Color(0xFF1B1512),
      surfaceContainerLow: Color(0xFF271F1B),
      surfaceContainer: AppColors.nightSurface,
      surfaceContainerHigh: Color(0xFF312823),
      surfaceContainerHighest: AppColors.nightSurfaceMuted,
      outline: AppColors.nightOutline,
      outlineVariant: Color(0xFF443930),
      inverseSurface: AppColors.paperCard,
      onInverseSurface: AppColors.ink,
      inversePrimary: AppColors.deepPink,
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
    );
  }

  static ThemeData _build({required Brightness brightness}) {
    final bool isDark = brightness == Brightness.dark;
    final ColorScheme scheme = _scheme(brightness);
    final TextTheme textTheme = AppTypography.textTheme(brightness: brightness);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: scheme.surfaceContainer,
      primaryColor: scheme.primary,
      dividerColor: scheme.outlineVariant,
      textTheme: textTheme,
      iconTheme: IconThemeData(color: scheme.onSurfaceVariant, size: 24),
      appBarTheme: AppBarThemeData(
        backgroundColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.headlineSmall?.copyWith(
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.cardAll,
          side: BorderSide(color: scheme.outline.withValues(alpha: 0.85)),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: scheme.surfaceContainerHighest,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        border: _inputBorder(scheme.outline),
        enabledBorder: _inputBorder(scheme.outline),
        focusedBorder: _inputBorder(scheme.tertiary, width: 1.6),
        errorBorder: _inputBorder(scheme.error),
        focusedErrorBorder: _inputBorder(scheme.error, width: 1.6),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        floatingLabelStyle: textTheme.labelMedium?.copyWith(
          color: scheme.tertiary,
          fontWeight: FontWeight.w600,
        ),
        prefixIconColor: scheme.onSurfaceVariant,
        suffixIconColor: scheme.onSurfaceVariant,
        errorStyle: textTheme.bodySmall?.copyWith(color: scheme.error),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          disabledBackgroundColor: scheme.primary.withValues(alpha: 0.4),
          disabledForegroundColor: scheme.onPrimary.withValues(alpha: 0.6),
          minimumSize: const Size(0, 54),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          side: BorderSide(
            color: isDark ? AppColors.deepPink : const Color(0xFFD78BA6),
          ),
          elevation: 0,
          textStyle: textTheme.labelLarge,
          overlayColor: scheme.onPrimary.withValues(alpha: 0.08),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: isDark ? AppColors.lightSage : AppColors.deepForest,
          backgroundColor: isDark
              ? scheme.secondaryContainer
              : AppColors.lightSage,
          disabledForegroundColor: scheme.onSurfaceVariant,
          minimumSize: const Size(0, 54),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          side: BorderSide(
            color: isDark ? AppColors.forest : AppColors.sage,
            width: 1.2,
          ),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: isDark ? AppColors.pink : AppColors.deepPink,
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.smAll),
          textStyle: textTheme.labelLarge,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark
            ? AppColors.nightSurface
            : AppColors.paperSecondary,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        elevation: 0,
        height: 74,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>((
          Set<WidgetState> states,
        ) {
          final bool selected = states.contains(WidgetState.selected);
          return AppTypography.monoLabel(
            textTheme,
            color: selected
                ? scheme.onSurface
                : (isDark ? AppColors.nightMuted : AppColors.brown),
            fontSize: 10,
          ).copyWith(fontWeight: selected ? FontWeight.w700 : FontWeight.w500);
        }),
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData?>((
          Set<WidgetState> states,
        ) {
          final bool selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? (isDark ? AppColors.pink : AppColors.deepPink)
                : (isDark ? AppColors.nightMuted : AppColors.brown),
            size: 24,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? AppColors.paperCard : AppColors.darkBrown,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: isDark ? AppColors.ink : AppColors.paperCard,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.mdAll,
          side: BorderSide(color: scheme.outline.withValues(alpha: 0.4)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.lgAll,
          side: BorderSide(color: scheme.outline),
        ),
        titleTextStyle: textTheme.headlineSmall,
        contentTextStyle: textTheme.bodyMedium,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: scheme.outline,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.lg),
          ),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerHighest,
        side: BorderSide(color: scheme.outline),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.pillAll),
        labelStyle: AppTypography.monoLabel(
          textTheme,
          color: scheme.onSurfaceVariant,
          fontSize: 11,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: isDark ? AppColors.pink : AppColors.deepPink,
        linearTrackColor: scheme.primaryContainer,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: scheme.onSurfaceVariant,
        textColor: scheme.onSurface,
      ),
    );
  }

  static OutlineInputBorder _inputBorder(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: AppRadius.mdAll,
      borderSide: BorderSide(color: color, width: width),
    );
  }
}
