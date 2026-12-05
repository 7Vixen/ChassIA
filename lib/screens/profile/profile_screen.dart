import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_spacing.dart';
import '../../models/app_user.dart';
import '../../models/model_info.dart';
import '../../providers/auth_provider.dart';
import '../../providers/history_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/api_service.dart';
import '../../services/notification_service.dart';
import '../../widgets/error_state.dart';
import '../../widgets/section_header.dart';
import 'add_friend_screen.dart';
import 'widgets/about_dialog.dart';
import 'widgets/friend_code_card.dart';
import 'widgets/profile_header_card.dart';
import 'widgets/profile_skeleton.dart';
import 'widgets/profile_stats_section.dart';
import 'widgets/settings_tile.dart';

/// Profil du joueur : identité, code ami, statistiques et préférences.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _notificationsBusy = false;
  ModelInfo? _modelInfo;
  bool _modelInfoLoading = false;
  String? _modelInfoError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadData();
    });
  }

  Future<void> _loadData() async {
    final AuthProvider auth = context.read<AuthProvider>();
    final HistoryProvider history = context.read<HistoryProvider>();
    await Future.wait<void>(<Future<void>>[
      auth.refreshProfile(),
      history.load(force: true),
    ]);
  }

  Future<void> _copyFriendCode() async {
    final String code = context.read<AuthProvider>().user?.friendCode ?? '';
    if (code.isEmpty) return;

    await Clipboard.setData(ClipboardData(text: code));
    HapticFeedback.selectionClick();
    if (!mounted) return;
    _showMessage('Code ami copié.');
  }

  Future<void> _toggleNotifications(bool enabled) async {
    if (_notificationsBusy) return;

    setState(() => _notificationsBusy = true);
    HapticFeedback.selectionClick();

    final NotificationService service = context.read<NotificationService>();
    bool success;
    if (enabled) {
      final bool granted = await service.requestPermission();
      success = granted && await service.scheduleDailyReminder();
    } else {
      await service.cancel();
      // L'état réel du service fait foi : si l'annulation échoue, le rappel
      // reste activé et l'interrupteur doit le refléter.
      success = !service.enabled;
    }

    if (!mounted) return;
    setState(() => _notificationsBusy = false);

    if (!success) {
      _showMessage(
        enabled
            ? 'Notifications refusées. Autorisez-les dans les paramètres '
                  'Android pour recevoir le rappel quotidien.'
            : 'Impossible de désactiver le rappel. Réessaie.',
      );
    } else {
      _showMessage(
        enabled ? 'Rappel quotidien activé.' : 'Rappel quotidien désactivé.',
      );
    }
  }

  /// Charge les informations du modèle via `ApiService` (jamais depuis le
  /// widget « À propos »).
  Future<void> _loadModelInfo({bool force = false}) async {
    if (_modelInfoLoading) return;
    if (!force && _modelInfo != null) return;

    final ApiService api = context.read<ApiService>();
    setState(() {
      _modelInfoLoading = true;
      _modelInfoError = null;
    });

    try {
      final ModelInfo info = await api.getModelInfo();
      if (!mounted) return;
      setState(() {
        _modelInfo = info;
        _modelInfoLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _modelInfoLoading = false;
        _modelInfoError = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _modelInfoLoading = false;
        _modelInfoError = 'Impossible de récupérer les informations du modèle.';
      });
    }
  }

  Future<void> _openAbout() async {
    HapticFeedback.selectionClick();

    if (_modelInfo == null) {
      await _loadModelInfo();
      if (!mounted) return;
    }

    final ModelInfo? info = _modelInfo;
    if (info != null) {
      await showAboutAppDialog(context, info: info);
      return;
    }

    await showAboutAppDialog(
      context,
      error:
          _modelInfoError ??
          'Impossible de récupérer les informations du modèle.',
      onRetry: () {
        Navigator.of(context).pop();
        unawaited(_openAbout());
      },
    );
  }

  Future<void> _openAddFriend() async {
    HapticFeedback.lightImpact();
    final bool? added = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const AddFriendScreen()),
    );
    if (!mounted || added != true) return;
    _showMessage('Ami ajouté à ton cercle.');
  }

  Future<void> _confirmSignOut() async {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Se déconnecter ?'),
          content: const Text(
            'Tu devras te reconnecter pour retrouver tes parties et ton '
            'classement.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Se déconnecter'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;
    HapticFeedback.mediumImpact();
    await context.read<AuthProvider>().signOut();
  }

  void _showMessage(String message) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AuthProvider auth = context.watch<AuthProvider>();
    final HistoryProvider history = context.watch<HistoryProvider>();
    final ThemeProvider themeProvider = context.watch<ThemeProvider>();
    final NotificationService notifications = context
        .watch<NotificationService>();
    final AppUser? user = auth.user;

    Widget body;
    if (user == null && auth.error != null) {
      body = _messageView(
        context,
        ErrorState(message: auth.error!, onRetry: () => auth.refreshProfile()),
      );
    } else if (user == null) {
      body = const ProfileSkeleton();
    } else {
      body = _content(
        context,
        auth,
        history,
        themeProvider,
        notifications,
        user,
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Actualiser',
            onPressed: auth.isBusy ? null : _loadData,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        color: theme.colorScheme.primary,
        child: body,
      ),
    );
  }

  Widget _content(
    BuildContext context,
    AuthProvider auth,
    HistoryProvider history,
    ThemeProvider themeProvider,
    NotificationService notifications,
    AppUser user,
  ) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool largeText = MediaQuery.textScalerOf(context).scale(14) > 18;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.sm,
        AppSpacing.screenHorizontal,
        AppSpacing.lg,
      ),
      children: <Widget>[
        ProfileHeaderCard(user: user),
        if (auth.error != null) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          _InlineError(
            message: auth.error!,
            onRetry: () => auth.refreshProfile(),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        FriendCodeCard(code: user.friendCode, onCopy: _copyFriendCode),
        const SizedBox(height: AppSpacing.lg),
        const SectionHeader(title: 'Mes statistiques'),
        const SizedBox(height: AppSpacing.sm),
        ProfileStatsSection(history: history),
        const SizedBox(height: AppSpacing.lg),
        const SectionHeader(title: 'Préférences'),
        const SizedBox(height: AppSpacing.sm),
        SettingsTile(
          icon: Icons.palette_outlined,
          title: 'Thème',
          subtitle: 'Apparence de l’application',
          footer: SegmentedButton<ThemeMode>(
            segments: const <ButtonSegment<ThemeMode>>[
              ButtonSegment<ThemeMode>(
                value: ThemeMode.system,
                label: Text('Système'),
              ),
              ButtonSegment<ThemeMode>(
                value: ThemeMode.light,
                label: Text('Clair'),
              ),
              ButtonSegment<ThemeMode>(
                value: ThemeMode.dark,
                label: Text('Sombre'),
              ),
            ],
            selected: <ThemeMode>{themeProvider.themeMode},
            direction: largeText ? Axis.vertical : Axis.horizontal,
            onSelectionChanged: (Set<ThemeMode> selection) {
              HapticFeedback.selectionClick();
              context.read<ThemeProvider>().setMode(selection.first);
            },
            showSelectedIcon: false,
            expandedInsets: EdgeInsets.zero,
            style: SegmentedButton.styleFrom(
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              textStyle: theme.textTheme.labelLarge,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SettingsTile(
          icon: Icons.notifications_active_outlined,
          title: 'Rappel quotidien',
          subtitle: notifications.enabled
              ? 'Activé : un rappel chaque jour'
              : 'Désactivé',
          trailing: _notificationsBusy
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Switch.adaptive(
                  value: notifications.enabled,
                  onChanged: _toggleNotifications,
                ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const SectionHeader(title: 'Plus'),
        const SizedBox(height: AppSpacing.sm),
        SettingsTile(
          icon: Icons.person_add_alt_1_outlined,
          title: 'Ajouter un ami',
          subtitle: 'Retrouve tes amis avec leur code à 6 caractères',
          onTap: _openAddFriend,
        ),
        const SizedBox(height: AppSpacing.sm),
        SettingsTile(
          icon: Icons.info_outline_rounded,
          title: 'À propos',
          subtitle: _modelInfoLoading
              ? 'Chargement des informations du modèle…'
              : _modelInfoError != null
              ? 'Informations du modèle indisponibles'
              : 'Version, modèle IA et informations',
          trailing: _modelInfoLoading
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
          onTap: _modelInfoLoading ? null : _openAbout,
        ),
        const SizedBox(height: AppSpacing.xl),
        SettingsTile(
          icon: Icons.logout_rounded,
          title: 'Se déconnecter',
          subtitle: 'Fermer la session sur cet appareil',
          destructive: true,
          onTap: _confirmSignOut,
        ),
        const SizedBox(height: AppSpacing.md),
        Center(
          child: Text(
            'ChassIA • Photographie. Découvre. Gagne.',
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  Widget _messageView(BuildContext context, Widget child) {
    final double height = MediaQuery.sizeOf(context).height * 0.6;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: <Widget>[
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: height),
          child: child,
        ),
      ],
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: AppRadius.mdAll,
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.cloud_off_outlined,
            size: 20,
            color: scheme.onErrorContainer,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onErrorContainer,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: scheme.onErrorContainer,
            ),
            child: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }
}
