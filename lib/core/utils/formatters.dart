import 'package:intl/intl.dart';

/// Formateurs d'affichage (français).
abstract final class Formatters {
  static final DateFormat _date = DateFormat('dd/MM/yyyy');
  static final DateFormat _shortDate = DateFormat('dd/MM');
  static final NumberFormat _points = NumberFormat.decimalPattern('fr');

  /// Date complète au format `jj/mm/aaaa`.
  static String date(DateTime? value) {
    if (value == null) return '—';
    return _date.format(value.toLocal());
  }

  /// Date courte au format `jj/mm` (graphiques, listes compactes).
  static String shortDate(DateTime? value) {
    if (value == null) return '—';
    return _shortDate.format(value.toLocal());
  }

  /// Points avec séparateur de milliers : `1 250 pts`.
  static String points(int value) => '${_points.format(value)} pts';

  /// Nombre formaté sans unité : `1 250`.
  static String number(int value) => _points.format(value);

  /// Durée au format `mm:ss` (ou `h:mm:ss` au-delà d'une heure).
  static String duration(Duration value) {
    final Duration d = value.isNegative ? Duration.zero : value;
    final int hours = d.inHours;
    final int minutes = d.inMinutes.remainder(60);
    final int seconds = d.inSeconds.remainder(60);
    final String mm = minutes.toString().padLeft(2, '0');
    final String ss = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      return '$hours:$mm:$ss';
    }
    return '$mm:$ss';
  }

  /// Durée en secondes (double venant du backend) au format `mm:ss`.
  static String seconds(double value) {
    return duration(Duration(milliseconds: (value * 1000).round()));
  }
}
