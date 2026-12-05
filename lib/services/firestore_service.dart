import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../firebase_bootstrap.dart';
import '../models/json_utils.dart';
import '../models/leaderboard_entry.dart';

/// Accès Firestore en lecture seule pour le classement temps réel.
///
/// Si Firebase n'est pas initialisé, [isAvailable] vaut `false` et les
/// providers utilisent l'API HTTP du backend à la place.
class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore})
    : _firestore =
          firestore ??
          (FirebaseBootstrap.available ? FirebaseFirestore.instance : null);

  final FirebaseFirestore? _firestore;

  bool get isAvailable => _firestore != null;

  /// Flux du classement général, ou `null` si Firestore est indisponible.
  Stream<List<LeaderboardEntry>>? watchLeaderboard({int limit = 50}) {
    final FirebaseFirestore? firestore = _firestore;
    if (firestore == null) return null;

    final String? myUid = _currentUid();

    // Collection publique dédiée au classement : elle ne contient ni email
    // ni données privées (voir `firestore.rules` et le backend).
    return firestore
        .collection('public_profiles')
        .orderBy('totalPoints', descending: true)
        .limit(limit)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
          return snapshot.docs
              .asMap()
              .entries
              .map((
                MapEntry<int, QueryDocumentSnapshot<Map<String, dynamic>>>
                entry,
              ) {
                final int index = entry.key;
                final QueryDocumentSnapshot<Map<String, dynamic>> doc =
                    entry.value;
                final Map<String, dynamic> data = doc.data();
                final String firstName = asString(
                  pick(data, const ['firstName', 'first_name']),
                );
                final String lastName = asString(
                  pick(data, const ['lastName', 'last_name']),
                );
                final String fullName = asString(data['fullName']).isNotEmpty
                    ? asString(data['fullName'])
                    : <String>[firstName, lastName]
                          .where((String part) => part.trim().isNotEmpty)
                          .join(' ')
                          .trim();

                return LeaderboardEntry(
                  uid: asString(data['uid']).isNotEmpty
                      ? asString(data['uid'])
                      : doc.id,
                  username: asString(data['username']),
                  fullName: fullName,
                  totalPoints: asInt(
                    pick(data, const ['totalPoints', 'total_points']),
                  ),
                  rank: index + 1,
                  isMe: doc.id == myUid,
                );
              })
              .toList(growable: false);
        });
  }

  String? _currentUid() {
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }
}
