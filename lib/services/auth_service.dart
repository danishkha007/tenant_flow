import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  late final GoogleSignIn _googleSignIn;

  User? _user;
  bool _isLoading = false;
  String? _errorMessage;

  // Getters
  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _user != null;
  String? get userEmail => _user?.email;
  String? get userName => _user?.displayName;
  String? get userPhotoUrl => _user?.photoURL;

  AuthService() {
    // Initialize GoogleSignIn with proper Drive scopes
    _googleSignIn = GoogleSignIn(
      scopes: [
        'email',
        'profile',
        'https://www.googleapis.com/auth/drive.file',
        'https://www.googleapis.com/auth/drive.appdata',
      ],
    );

    _auth.authStateChanges().listen(_onAuthStateChanged);
  }

  void _onAuthStateChanged(User? user) {
    _user = user;
    _errorMessage = null;
    print('Auth state changed: ${user?.email ?? 'No user'}');
    notifyListeners();
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String? error) {
    _errorMessage = error;
    print('Auth error: $error');
    notifyListeners();
  }

  Future<UserCredential?> signInWithGoogle() async {
    try {
      _setLoading(true);
      _setError(null);

      // Clear any existing sign-in
      // await _googleSignIn.signOut();

      // Trigger the authentication flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        _setLoading(false);
        return null; // User cancelled the sign-in
      }

      // Obtain the auth details from the request
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // Create a new credential
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Sign in to Firebase with the Google credential
      final UserCredential userCredential =
          await _auth.signInWithCredential(credential);
      print('Successfully signed in: ${userCredential.user?.email}');
      return userCredential;
    } catch (e) {
      print('Google sign in error: $e');
      _setError('Sign in failed: ${e.toString()}');
      return null;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signOut() async {
    try {
      _setLoading(true);
      _setError(null);
      await Future.wait([
        _auth.signOut(),
        _googleSignIn.signOut(),
      ]);
      print('Successfully signed out');
    } catch (e) {
      print('Sign out error: $e');
      _setError('Sign out failed: ${e.toString()}');
    } finally {
      _setLoading(false);
    }
  }

  // Get Google Sign-In account for Drive API access
  Future<GoogleSignInAccount?> getGoogleSignInAccount() async {
    try {
      // Try to get current signed-in account
      GoogleSignInAccount? account = _googleSignIn.currentUser;

      if (account == null) {
        // Try silent sign in first
        account = await _googleSignIn.signInSilently();
      }

      return account;
    } catch (e) {
      print('Error getting Google Sign-In account: $e');
      return null;
    }
  }

  // Get auth headers for Google APIs
  Future<Map<String, String>?> getAuthHeaders() async {
    try {
      final account = await getGoogleSignInAccount();
      if (account != null) {
        return await account.authHeaders;
      }
      return null;
    } catch (e) {
      print('Error getting auth headers: $e');
      return null;
    }
  }

  void clearError() {
    _setError(null);
  }
}
