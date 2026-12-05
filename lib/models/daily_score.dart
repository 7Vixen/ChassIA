/// Score agrégé d'une journée, utilisé par le graphique hebdomadaire.
class DailyScore {
  const DailyScore({required this.date, this.score = 0});

  final DateTime date;
  final int score;
}
