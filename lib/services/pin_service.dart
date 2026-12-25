import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'backend.dart';

/// The parental PIN of the logged-in user.
class PinService {
  static DocumentReference<Map<String, dynamic>> get _userDoc =>
      Backend.firestore.collection('users').doc(Backend.auth.currentUser!.uid);

  /// Null when no PIN was set yet.
  static Future<String?> read() async {
    final pin = (await _userDoc.get()).data()?['parentalPin'] as String?;
    return pin == null || pin.isEmpty ? null : pin;
  }

  /// Without internet Firestore keeps the PIN on the device and sends it later,
  /// so there is no need to wait for the server any longer than this.
  static Future<void> save(String pin) => _userDoc.set({
        'parentalPin': pin,
        'pinSetAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)).timeout(const Duration(seconds: 5), onTimeout: () {});

  /// Makes sure a parent, not the child, is holding the device.
  static Future<bool> isAccountPassword(String password) async {
    final user = Backend.auth.currentUser!;
    try {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: user.email!, password: password.trim()),
      );
      return true;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') return false;
      rethrow;
    }
  }
}
