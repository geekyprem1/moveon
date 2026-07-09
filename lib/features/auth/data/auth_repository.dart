import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../domain/app_user.dart';

class AuthRepository {
  final FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  bool _googleInitialized = false;

  AuthRepository({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
  })  : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  /// Stream of authentication status
  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  /// Get currently signed-in Firebase user
  User? get currentUser => _firebaseAuth.currentUser;

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    await _googleSignIn.initialize();
    _googleInitialized = true;
  }

  /// Fetch AppUser profile from Firestore
  Future<AppUser?> getAppUser(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        return AppUser.fromJson(doc.data()!);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Watch AppUser profile from Firestore (Stream)
  Stream<AppUser?> watchAppUser(String uid) {
    return _firestore
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((doc) {
          if (doc.exists && doc.data() != null) {
            return AppUser.fromJson(doc.data()!);
          }
          return null;
        });
  }

  /// Ensure a Firestore profile exists for the signed-in Firebase user.
  Future<void> _ensureUserDocument(User user) async {
    final docRef = _firestore.collection('users').doc(user.uid);
    final doc = await docRef.get();
    if (doc.exists) return;

    final newUser = AppUser(
      uid: user.uid,
      email: user.email?.trim() ?? '',
      name: user.displayName,
      onboarded: false,
    );
    await docRef.set(newUser.toJson());
  }

  /// Sign In with Email & Password
  Future<UserCredential> signIn(String email, String password) async {
    return await _firebaseAuth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password.trim(),
    );
  }

  /// Sign Up with Email & Password
  Future<UserCredential> signUp(String email, String password) async {
    final credential = await _firebaseAuth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password.trim(),
    );

    if (credential.user != null) {
      await _ensureUserDocument(credential.user!);
    }

    return credential;
  }

  /// Sign in with Google.
  ///
  /// Returns [UserCredential] on success, or `null` if the user canceled
  /// the Google account picker.
  Future<UserCredential?> signInWithGoogle() async {
    await _ensureGoogleInitialized();

    final GoogleSignInAccount googleUser;
    try {
      googleUser = await _googleSignIn.authenticate();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return null;
      }
      rethrow;
    }

    final idToken = googleUser.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw FirebaseAuthException(
        code: 'missing-id-token',
        message:
            'Google Sign-In did not return an ID token. Ensure Google Sign-In is enabled in Firebase and SHA-1 is configured.',
      );
    }

    final credential = GoogleAuthProvider.credential(idToken: idToken);
    final userCredential =
        await _firebaseAuth.signInWithCredential(credential);

    if (userCredential.user != null) {
      await _ensureUserDocument(userCredential.user!);
    }

    return userCredential;
  }

  /// Sign Out (Firebase + Google)
  Future<void> signOut() async {
    try {
      await _ensureGoogleInitialized();
      await _googleSignIn.signOut();
    } catch (_) {
      // Google may not have been used this session — still sign out of Firebase.
    }
    await _firebaseAuth.signOut();
  }

  /// Send Password Reset Email
  Future<void> sendPasswordResetEmail(String email) async {
    await _firebaseAuth.sendPasswordResetEmail(email: email.trim());
  }

  /// Update last active timestamp
  Future<void> updateUserActiveTimestamp(String uid) async {
    try {
      final docRef = _firestore.collection('users').doc(uid);
      await docRef.update({
        'lastActiveAt': Timestamp.fromDate(DateTime.now()),
      });
    } catch (_) {
      // Ignore if update fails (offline mode etc.)
    }
  }

  /// Wipe all user data in Firestore (subcollections and parent)
  Future<void> wipeUserData(String uid) async {
    final userRef = _firestore.collection('users').doc(uid);

    Future<void> deleteCollection(String name) async {
      final snap = await userRef.collection(name).get();
      for (var doc in snap.docs) {
        await doc.reference.delete();
      }
    }

    await deleteCollection('letters');
    await deleteCollection('moods');
    await deleteCollection('tasks');
    await deleteCollection('emergency_clicks');
    await deleteCollection('sos_completions');

    await userRef.delete();
  }

  /// Update user record (e.g. for reset streak or updating details)
  Future<void> updateUser(AppUser user) async {
    await _firestore
        .collection('users')
        .doc(user.uid)
        .set(user.toJson(), SetOptions(merge: true));
  }
}
