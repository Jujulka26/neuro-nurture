import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'backend.dart';

class FirestoreService {
  /// Saves a score without making the child wait. Without internet Firestore
  /// keeps it on the device and sends it later, so this never blocks a game.
  void saveGameScore({required String gameName, required int score}) {
    final user = Backend.auth.currentUser;
    if (user == null) return;
    Backend.firestore.collection('game_scores').add({
      'userId': user.uid,
      'gameName': gameName,
      'score': score,
      'timestamp': FieldValue.serverTimestamp(),
    }).then((_) {}, onError: (Object e) => debugPrint('Score not saved: $e'));
  }
}
