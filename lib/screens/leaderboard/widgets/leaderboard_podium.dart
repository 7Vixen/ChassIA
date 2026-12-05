import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../models/leaderboard_entry.dart';
import 'podium_tile.dart';

/// Podium des trois premiers joueurs, dans l'ordre 2 – 1 – 3.
class LeaderboardPodium extends StatelessWidget {
  const LeaderboardPodium({super.key, required this.top});

  final List<LeaderboardEntry> top;

  LeaderboardEntry? _at(int index) {
    if (index < 0 || index >= top.length) return null;
    return top[index];
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Expanded(child: PodiumTile(place: 2, baseHeight: 88, entry: _at(1))),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: PodiumTile(place: 1, baseHeight: 116, entry: _at(0))),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: PodiumTile(place: 3, baseHeight: 72, entry: _at(2))),
      ],
    );
  }
}
