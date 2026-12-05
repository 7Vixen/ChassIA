import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_spacing.dart';
import '../../models/leaderboard_entry.dart';
import '../../providers/leaderboard_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_state.dart';
import '../../widgets/section_header.dart';
import '../profile/add_friend_screen.dart';
import 'widgets/leaderboard_podium.dart';
import 'widgets/leaderboard_skeleton.dart';
import 'widgets/leaderboard_tile.dart';

/// Classement général et classement entre amis.
class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen>
    with WidgetsBindingObserver {
  LeaderboardScope _scope = LeaderboardScope.global;
  bool _switchingScope = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<LeaderboardProvider>().load(force: true);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Rafraîchit le classement au retour dans l'application.
    if (state == AppLifecycleState.resumed && mounted) {
      _loadCurrent(force: true);
    }
  }

  Future<void> _loadCurrent({bool force = true}) async {
    if (!mounted) return;
    final LeaderboardProvider provider = context.read<LeaderboardProvider>();
    if (_scope == LeaderboardScope.friends) {
      await provider.loadFriends(force: force);
    } else {
      await provider.load(scope: LeaderboardScope.global, force: force);
    }
  }

  Future<void> _onScopeChanged(Set<LeaderboardScope> selection) async {
    final LeaderboardScope scope = selection.first;
    if (scope == _scope) return;

    HapticFeedback.selectionClick();
    await _selectScope(scope);
  }

  Future<void> _selectScope(LeaderboardScope scope) async {
    if (!mounted) return;
    final LeaderboardProvider provider = context.read<LeaderboardProvider>();

    setState(() {
      _scope = scope;
      _switchingScope = true;
    });

    try {
      if (scope == LeaderboardScope.friends) {
        // Le provider ignore une demande tant qu'un chargement est en cours :
        // on attend la fin du chargement global avant de charger les amis.
        await _waitForIdle(provider);
        if (!mounted) return;
        await provider.loadFriends(force: true);
      } else {
        await provider.load(scope: LeaderboardScope.global, force: true);
      }
    } finally {
      if (mounted) {
        setState(() => _switchingScope = false);
      }
    }
  }

  Future<void> _waitForIdle(LeaderboardProvider provider) async {
    for (int attempt = 0; attempt < 40 && provider.isLoading; attempt++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      if (!mounted) return;
    }
  }

  Future<void> _refresh() => _loadCurrent(force: true);

  Future<void> _openAddFriend() async {
    HapticFeedback.lightImpact();
    final bool? added = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const AddFriendScreen()),
    );
    if (!mounted || added != true) return;

    await _selectScope(LeaderboardScope.friends);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Votre liste d’amis a été mise à jour.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool largeText = MediaQuery.textScalerOf(context).scale(14) > 18;
    final LeaderboardProvider provider = context.watch<LeaderboardProvider>();
    final bool friendsTab = _scope == LeaderboardScope.friends;
    final List<LeaderboardEntry> entries = friendsTab
        ? provider.friends
        : provider.entries;
    final String? error = friendsTab ? provider.friendError : provider.error;
    final bool hasData = entries.isNotEmpty;
    final bool initialLoading =
        (provider.isLoading || _switchingScope) && !hasData;

    Widget body;
    if (initialLoading) {
      body = LeaderboardSkeleton(showPodium: !friendsTab);
    } else if (!hasData && error != null) {
      body = _messageView(
        context,
        ErrorState(message: error, onRetry: () => _loadCurrent(force: true)),
      );
    } else if (!hasData) {
      body = _messageView(
        context,
        friendsTab
            ? EmptyState(
                title: 'Aucun ami pour l’instant',
                message:
                    'Ajoutez un ami avec son code à 6 caractères pour comparer '
                    'vos scores.',
                icon: Icons.group_add_outlined,
                actionLabel: 'Ajouter un ami',
                onAction: _openAddFriend,
              )
            : EmptyState(
                title: 'Classement vide',
                message:
                    'Aucun joueur n’est encore classé. Jouez une partie pour '
                    'être le premier sur le podium.',
                icon: Icons.leaderboard_outlined,
                actionLabel: 'Actualiser',
                onAction: () => _loadCurrent(force: true),
              ),
      );
    } else {
      body = _content(context, provider, entries, friendsTab, error);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Classement'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Actualiser',
            onPressed: provider.isLoading ? null : _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.sm,
              AppSpacing.screenHorizontal,
              AppSpacing.sm,
            ),
            child: SegmentedButton<LeaderboardScope>(
              segments: const <ButtonSegment<LeaderboardScope>>[
                ButtonSegment<LeaderboardScope>(
                  value: LeaderboardScope.global,
                  icon: Icon(Icons.public_rounded),
                  label: Text('Global'),
                ),
                ButtonSegment<LeaderboardScope>(
                  value: LeaderboardScope.friends,
                  icon: Icon(Icons.group_outlined),
                  label: Text('Amis'),
                ),
              ],
              selected: <LeaderboardScope>{_scope},
              onSelectionChanged: _onScopeChanged,
              showSelectedIcon: false,
              expandedInsets: EdgeInsets.zero,
              direction: largeText ? Axis.vertical : Axis.horizontal,
              style: SegmentedButton.styleFrom(
                minimumSize: const Size(0, 48),
                textStyle: theme.textTheme.labelLarge,
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              color: theme.colorScheme.primary,
              child: body,
            ),
          ),
        ],
      ),
    );
  }

  Widget _content(
    BuildContext context,
    LeaderboardProvider provider,
    List<LeaderboardEntry> entries,
    bool friendsTab,
    String? error,
  ) {
    final String countLabel = entries.length > 1
        ? '${entries.length} ${friendsTab ? 'amis' : 'joueurs'}'
        : '${entries.length} ${friendsTab ? 'ami' : 'joueur'}';

    final List<Widget> header = <Widget>[
      if (!friendsTab) ...<Widget>[
        LeaderboardPodium(top: entries.take(3).toList(growable: false)),
        const SizedBox(height: AppSpacing.lg),
        SectionHeader(title: 'Classement complet', subtitle: countLabel),
      ] else ...<Widget>[
        AppButton(
          label: 'Ajouter un ami',
          icon: Icons.person_add_alt_1_rounded,
          onPressed: _openAddFriend,
        ),
        const SizedBox(height: AppSpacing.lg),
        SectionHeader(title: 'Tes amis', subtitle: countLabel),
      ],
      if (error != null) ...<Widget>[
        const SizedBox(height: AppSpacing.sm),
        _InlineError(message: error, onRetry: () => _loadCurrent(force: true)),
      ],
      const SizedBox(height: AppSpacing.sm),
    ];

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: <Widget>[
        if (provider.isLoading)
          const SliverToBoxAdapter(
            child: LinearProgressIndicator(minHeight: 2),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.sm,
            AppSpacing.screenHorizontal,
            0,
          ),
          sliver: SliverList.list(children: header),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            0,
            AppSpacing.screenHorizontal,
            AppSpacing.lg,
          ),
          sliver: SliverList.separated(
            itemCount: entries.length,
            itemBuilder: (BuildContext context, int index) {
              return LeaderboardTile(entry: entries[index], index: index);
            },
            separatorBuilder: (BuildContext context, int index) {
              return const SizedBox(height: AppSpacing.sm);
            },
          ),
        ),
      ],
    );
  }

  Widget _messageView(BuildContext context, Widget child) {
    final double height = MediaQuery.sizeOf(context).height * 0.55;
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
