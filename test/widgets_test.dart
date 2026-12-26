import 'package:app_flutter_projet/widgets/app_button.dart';
import 'package:app_flutter_projet/widgets/app_card.dart';
import 'package:app_flutter_projet/widgets/botanical_art.dart';
import 'package:app_flutter_projet/widgets/folder_tabs.dart';
import 'package:app_flutter_projet/widgets/stamp_badge.dart';
import 'package:app_flutter_projet/widgets/empty_state.dart';
import 'package:app_flutter_projet/widgets/error_state.dart';
import 'package:app_flutter_projet/widgets/points_badge.dart';
import 'package:app_flutter_projet/widgets/section_header.dart';
import 'package:app_flutter_projet/widgets/stat_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    home: Scaffold(
      body: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  );
}

void main() {
  group('AppButton', () {
    testWidgets('affiche le libellé et déclenche l’action', (tester) async {
      int taps = 0;
      await tester.pumpWidget(
        _wrap(AppButton(label: 'Jouer', onPressed: () => taps++)),
      );

      expect(find.text('Jouer'), findsOneWidget);
      await tester.tap(find.text('Jouer'));
      expect(taps, 1);
    });

    testWidgets('désactive l’action pendant le chargement', (tester) async {
      int taps = 0;
      await tester.pumpWidget(
        _wrap(
          AppButton(label: 'Envoi', loading: true, onPressed: () => taps++),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(FilledButton));
      expect(taps, 0);
    });
  });

  group('États', () {
    testWidgets('EmptyState affiche message et action', (tester) async {
      int taps = 0;
      await tester.pumpWidget(
        _wrap(
          EmptyState(
            title: 'Aucun jeu',
            message: 'Reviens plus tard.',
            actionLabel: 'Réessayer',
            onAction: () => taps++,
          ),
        ),
      );

      expect(find.text('Aucun jeu'), findsOneWidget);
      expect(find.text('Reviens plus tard.'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      expect(taps, 1);
    });

    testWidgets('ErrorState affiche le message et relance', (tester) async {
      int retries = 0;
      await tester.pumpWidget(
        _wrap(
          ErrorState(message: 'Serveur injoignable.', onRetry: () => retries++),
        ),
      );

      expect(find.text('Serveur injoignable.'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      expect(retries, 1);
    });
  });

  group('Composants du design system', () {
    testWidgets('PointsBadge formate les points', (tester) async {
      await tester.pumpWidget(_wrap(const PointsBadge(points: 1250)));

      expect(find.textContaining('1'), findsWidgets);
      expect(find.textContaining('250'), findsOneWidget);
      expect(find.textContaining('pts'), findsOneWidget);
    });

    testWidgets('SectionHeader affiche titre, sous-titre et action', (
      tester,
    ) async {
      int taps = 0;
      await tester.pumpWidget(
        _wrap(
          SectionHeader(
            title: 'Jouer maintenant',
            subtitle: 'Choisis un jeu',
            actionLabel: 'Tout voir',
            onAction: () => taps++,
          ),
        ),
      );

      expect(find.text('Jouer maintenant'), findsOneWidget);
      expect(find.text('Choisis un jeu'), findsOneWidget);
      await tester.tap(find.text('Tout voir'));
      expect(taps, 1);
    });

    testWidgets('StatTile affiche valeur et libellé', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const SizedBox(
            width: 200,
            child: StatTile(
              label: 'Parties jouées',
              value: '12',
              icon: Icons.sports_esports_outlined,
            ),
          ),
        ),
      );

      expect(find.text('12'), findsOneWidget);
      expect(find.text('Parties jouées'), findsOneWidget);
    });

    testWidgets('AppCard réagit au tap', (tester) async {
      int taps = 0;
      await tester.pumpWidget(
        _wrap(AppCard(onTap: () => taps++, child: const Text('Contenu'))),
      );

      await tester.tap(find.text('Contenu'));
      expect(taps, 1);
    });
  });

  group('Composants vintage', () {
    testWidgets('FolderTabBar sélectionne un onglet', (tester) async {
      int selected = 0;
      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return FolderTabBar(
                tabs: const <FolderTab>[
                  FolderTab(label: 'Toutes'),
                  FolderTab(label: 'Réussies', icon: Icons.check),
                ],
                selectedIndex: selected,
                onSelected: (int index) => setState(() => selected = index),
              );
            },
          ),
        ),
      );

      expect(find.text('Toutes'), findsOneWidget);
      await tester.tap(find.text('Réussies'));
      await tester.pumpAndSettle();
      expect(selected, 1);
    });

    testWidgets('BotanicalArt, StampBadge et InkLabel se dessinent', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const Column(
            children: <Widget>[
              BotanicalArt(motif: BotanicalMotif.bloom, size: 64),
              StampBadge(child: Icon(Icons.check)),
              InkLabel(label: 'Réussi'),
            ],
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });
}
