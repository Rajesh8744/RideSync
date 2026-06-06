import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  static bool _initialized = false;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<void> initGoogleSignIn() async {
    if (_initialized) return;
    try {
      await GoogleSignIn.instance.initialize(
        serverClientId: '27118630198-dccg4pesvdkta0mpk3c69i7ptqk6mf0o.apps.googleusercontent.com',
      );
      _initialized = true;
      debugPrint('[AuthService] GoogleSignIn initialized OK');
    } catch (e) {
      debugPrint('[AuthService] initGoogleSignIn error: $e');
    }
  }

  Future<User?> signInWithGoogle() async {
    try {
      debugPrint('[AuthService] Calling GoogleSignIn.instance.authenticate()...');

      final GoogleSignInAccount googleUser =
          await GoogleSignIn.instance.authenticate();

      debugPrint('[AuthService] Got account: ${googleUser.email}');

      final GoogleSignInAuthentication googleAuth = googleUser.authentication;

      if (googleAuth.idToken == null) {
        debugPrint('[AuthService] idToken is NULL!');
        throw Exception('idToken is null.');
      }

      debugPrint('[AuthService] idToken OK, signing into Firebase...');

      final AuthCredential credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      final UserCredential result = await _auth.signInWithCredential(credential);
      debugPrint('[AuthService] Firebase sign-in success: ${result.user?.uid}');
      return result.user;

    } catch (e) {
      debugPrint('[AuthService] Exception: $e');
      rethrow;
    }
  }

  Future<void> signOut() async {
    await GoogleSignIn.instance.signOut();
    await _auth.signOut();
  }
}
