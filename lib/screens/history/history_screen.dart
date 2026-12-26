import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_spacing.dart';
import '../../models/history_entry.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/history_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_state.dart';
import '../../widgets/folder_tabs.dart';
import '../../widgets/section_header.dart';
import 'widgets/history_skeleton.dart';
import 'widgets/history_summary_card.dart';
import 'widgets/history_tile.dart';
import 'widgets/weekly_activity_chart.dart';

/// Historique des parties, statistiques et activité de la semaine.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  // Filtre des parties via les onglets de dossier : 0 toutes, 1 réussies,
  // 2 échouées.
  int _filter = 0;

  @override
  void initState() {
    super.initState();
    // Chargement à l'ouverture, même si des données sont déjà en cache.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<HistoryProvider>().load(force: true);
      context.read<CatalogProvider>().load();
    });
  }

  Future<void> _refresh() async {
    final HistoryProvider history = context.read<HistoryProvider>();
    final CatalogProvider catalog = context.read<CatalogProvider>();
    await Future.wait<void>(<Future<void>>[
      history.load(force: true),
      catalog.load(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final HistoryProvider history = context.watch<HistoryProvider>();
    final CatalogProvider catalog = context.watch<CatalogProvider>();
    final bool hasEntries = history.entries.isNotEmpty;
    final bool initialLoading = history.isLoading && !hasEntries;

    Widget body;
    if (initialLoading) {
      body = const HistorySkeleton();
    } else if (!hasEntries && history.error != null) {
      body = _messageView(
        context,
        ErrorState(
          message: history.error!,
          onRetry: () => history.load(force: true),
        ),
      );
    } else if (!hasEntries) {
      body = _messageView(
        context,
        EmptyState(
          title: 'Aucune partie pour le moment',
          message:
              'Vos parties et vos scores apparaîtront ici. Rendez-vous dans '
              'l’onglet Jeux pour lancer votre première chasse.',
          icon: Icons.history_rounded,
          actionLabel: 'Actualiser',
          onAction: () => history.load(force: true),
        ),
      );
    } else {
      body = _content(context, history, catalog);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Actualiser',
            onPressed: history.isLoading ? null : _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        color: Theme.of(context).colorScheme.primary,
        child: body,
      ),
    );
  }

  Widget _content(
    BuildContext context,
    HistoryProvider history,
    CatalogProvider catalog,
  ) {
    final List<HistoryEntry> all = history.entries;
    final List<HistoryEntry> entries = switch (_filter) {
      1 => all.where((HistoryEntry e) => e.success).toList(growable: false),
      2 => all.where((HistoryEntry e) => !e.success).toList(growable: false),
      _ => all,
    };

    final List<Widget> header = <Widget>[
      HistorySummaryCard(
        gamesPlayed: history.gamesPlayed,
        successes: history.successes,
        successRate: history.successRate,
      ),
      const SizedBox(height: AppSpacing.md),
      WeeklyActivityChart(scores: history.weeklyScores()),
      const SizedBox(height: AppSpacing.lg),
      FolderTabBar(
        tabs: const <FolderTab>[
          FolderTab(label: 'Toutes', icon: Icons.list_alt_outlined),
          FolderTab(label: 'Réussies', icon: Icons.check_circle_outline),
          FolderTab(label: 'Échouées', icon: Icons.cancel_outlined),
        ],
        selectedIndex: _filter,
        onSelected: (int index) => setState(() => _filter = index),
      ),
      const SizedBox(height: AppSpacing.md),
      SectionHeader(
        title: 'Dernières parties',
        subtitle: history.gamesPlayed > 1
            ? '${history.gamesPlayed} parties enregistrées'
            : '${history.gamesPlayed} partie enregistrée',
      ),
      if (history.error != null) ...<Widget>[
        const SizedBox(height: AppSpacing.sm),
        _InlineError(
          message: history.error!,
          onRetry: () => history.load(force: true),
        ),
      ],
      const SizedBox(height: AppSpacing.sm),
    ];

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: <Widget>[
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
          sliver: entries.isEmpty
              ? SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.lg,
                    ),
                    child: Text(
                      'Aucune partie ne correspond à cet onglet.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              : SliverList.separated(
                  itemCount: entries.length,
                  itemBuilder: (BuildContext context, int index) {
                    final HistoryEntry entry = entries[index];
                    return HistoryTile(
                      entry: entry,
                      categoryName:
                          catalog.categoryById(entry.categoryId)?.name ?? '',
                      index: index,
                    );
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
    final double height = MediaQuery.sizeOf(context).height * 0.62;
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
