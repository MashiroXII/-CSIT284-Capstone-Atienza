import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Real accounts with Firebase Authentication (email + password).
///
/// - Profile (name, student ID) is stored in  users/{uid}
/// - An administrator is any account that has a document at  admins/{uid}.
///   Only you can create that document, from the Firebase console.
class AuthProvider extends ChangeNotifier {
  AuthProvider() {
    _sub = _auth.authStateChanges().listen(_onAuthChanged);
  }

  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;
  StreamSubscription<User?>? _sub;

  User? _user;
  String _name = '';
  String _studentId = '';
  bool _isAdmin = false;
  bool _registering = false;

  /// True until Firebase tells us whether someone is already signed in.
  bool initializing = true;

  bool get isLoggedIn => _user != null;
  bool get isAdmin => _isAdmin;
  String? get uid => _user?.uid;
  String get displayName => _name.isNotEmpty ? _name : (_user?.email ?? 'Student');
  String get studentId => _studentId;

  Future<void> _onAuthChanged(User? user) async {
    if (_registering) return; // register() finishes the setup itself

    if (user == null) {
      _user = null;
      _name = '';
      _studentId = '';
      _isAdmin = false;
    } else {
      await _loadProfile(user);
      _user = user;
    }
    initializing = false;
    notifyListeners();
  }

  Future<void> _loadProfile(User user) async {
    try {
      final results = await Future.wait([
        _db.collection('users').doc(user.uid).get(),
        _db.collection('admins').doc(user.uid).get(),
      ]);
      final profile = results[0].data();
      _name = (profile?['name'] as String?) ?? '';
      _studentId = (profile?['studentId'] as String?) ?? '';
      _isAdmin = results[1].exists;
    } catch (_) {
      _name = '';
      _studentId = '';
      _isAdmin = false;
    }
  }

  /// Returns null on success, or a message to show the user.
  Future<String?> signIn(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return null;
    } on FirebaseAuthException catch (e) {
      return _message(e);
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  /// Returns null on success, or a message to show the user.
  Future<String?> register({
    required String name,
    required String studentId,
    required String email,
    required String password,
  }) async {
    _registering = true;
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await _db.collection('users').doc(cred.user!.uid).set({
        'name': name.trim(),
        'studentId': studentId.trim(),
        'email': email.trim(),
        'createdAt': Timestamp.now(),
      });
      _registering = false;
      await _onAuthChanged(cred.user);
      return null;
    } on FirebaseAuthException catch (e) {
      return _message(e);
    } catch (_) {
      await _auth.signOut();
      return 'Could not finish creating the account. Please sign in again.';
    } finally {
      _registering = false;
    }
  }

  Future<void> logout() => _auth.signOut();

  String _message(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'That email address is not valid.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Wrong email or password.';
      case 'email-already-in-use':
        return 'An account with that email already exists.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'network-request-failed':
        return 'No internet connection.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'operation-not-allowed':
        return 'Email sign-in is not turned on in Firebase yet.';
      default:
        return 'Something went wrong (${e.code}).';
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
