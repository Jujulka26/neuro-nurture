import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// The one place the app gets Firebase from, so tests can use a pretend one.
class Backend {
  @visibleForTesting
  static FirebaseAuth? testAuth;
  @visibleForTesting
  static FirebaseFirestore? testFirestore;

  static FirebaseAuth get auth => testAuth ?? FirebaseAuth.instance;
  static FirebaseFirestore get firestore => testFirestore ?? FirebaseFirestore.instance;
}
