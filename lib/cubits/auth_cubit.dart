import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive_flutter/hive_flutter.dart';

class AuthState {
  final bool isAuthenticated;
  final bool isLoading;
  final String? error;
  final User? user;
  final Map<String, dynamic>? userData;
  final bool isOnline;

  AuthState({
    this.isAuthenticated = false,
    this.isLoading = false,
    this.error,
    this.user,
    this.userData,
    this.isOnline = true,
  });

  AuthState copyWith({
    bool? isAuthenticated,
    bool? isLoading,
    String? error,
    User? user,
    Map<String, dynamic>? userData,
    bool? isOnline,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      user: user ?? this.user,
      userData: userData ?? this.userData,
      isOnline: isOnline ?? this.isOnline,
    );
  }
}

class AuthCubit extends Cubit<AuthState> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  late Box _authBox;

  AuthCubit() : super(AuthState()) {
    _init();
  }

  Future<void> _init() async {
    _authBox = Hive.box('auth');
    _loadAuthState();
    _auth.authStateChanges().listen((User? user) {
      if (user != null) {
        _loadUserData(user.uid);
      } else {
        emit(state.copyWith(
          isAuthenticated: false,
          user: null,
          userData: null,
        ));
      }
    });
  }

  Future<void> _loadAuthState() async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        await _loadUserData(user.uid);
      } else {
        // Try to load from Hive (offline mode)
        final savedUserId = _authBox.get('userId');
        final savedUserData = _authBox.get('userData');
        if (savedUserId != null && savedUserData != null) {
          emit(state.copyWith(
            isAuthenticated: true,
            userData: Map<String, dynamic>.from(savedUserData),
            isOnline: false,
          ));
        }
      }
    } catch (e) {
      // Ignore errors on load
    }
  }

  Future<void> _loadUserData(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      if (doc.exists) {
        final userData = doc.data()!;
        userData['id'] = userId;
        
        // Save to Hive for offline access
        _authBox.put('userId', userId);
        _authBox.put('userData', userData);
        
        emit(state.copyWith(
          isAuthenticated: true,
          user: _auth.currentUser,
          userData: userData,
          isOnline: true,
        ));
      }
    } catch (e) {
      // If offline, try to load from Hive
      final savedUserData = _authBox.get('userData');
      if (savedUserData != null) {
        emit(state.copyWith(
          isAuthenticated: true,
          user: _auth.currentUser,
          userData: Map<String, dynamic>.from(savedUserData),
          isOnline: false,
        ));
      }
    }
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    String? username,
  }) async {
    emit(state.copyWith(isLoading: true, error: null));

    try {
      // Create user in Firebase Auth
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = userCredential.user;
      if (user != null) {
        // Save user data to Firestore
        final userData = {
          'email': email,
          'firstName': firstName,
          'lastName': lastName,
          'username': username ?? email.split('@')[0],
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        };

        await _firestore.collection('users').doc(user.uid).set(userData);

        // Save to Hive for offline access
        userData['id'] = user.uid;
        _authBox.put('userId', user.uid);
        _authBox.put('userData', userData);

        emit(state.copyWith(
          isAuthenticated: true,
          isLoading: false,
          user: user,
          userData: userData,
          isOnline: true,
          error: null,
        ));
      }
    } on FirebaseAuthException catch (e) {
      String errorMessage = 'Sign up failed';
      switch (e.code) {
        case 'weak-password':
          errorMessage = 'The password provided is too weak.';
          break;
        case 'email-already-in-use':
          errorMessage = 'The account already exists for that email.';
          break;
        case 'invalid-email':
          errorMessage = 'The email address is invalid.';
          break;
        default:
          errorMessage = e.message ?? errorMessage;
      }
      emit(state.copyWith(
        isLoading: false,
        error: errorMessage,
      ));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        error: e.toString(),
      ));
    }
  }

  Future<void> login(String email, String password) async {
    emit(state.copyWith(isLoading: true, error: null));

    try {
      // Sign in with Firebase Auth
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = userCredential.user;
      if (user != null) {
        // Check if user exists in Firestore
        final doc = await _firestore.collection('users').doc(user.uid).get();
        
        if (doc.exists) {
          // User exists, load their data
          await _loadUserData(user.uid);
        } else {
          // User doesn't exist in Firestore, they need to sign up
          await _auth.signOut();
          emit(state.copyWith(
            isLoading: false,
            error: 'User not found. Please sign up first.',
          ));
        }
      }
    } on FirebaseAuthException catch (e) {
      String errorMessage = 'Login failed';
      switch (e.code) {
        case 'user-not-found':
          errorMessage = 'No user found for that email. Please sign up first.';
          break;
        case 'wrong-password':
          errorMessage = 'Wrong password provided.';
          break;
        case 'invalid-email':
          errorMessage = 'The email address is invalid.';
          break;
        case 'user-disabled':
          errorMessage = 'This user account has been disabled.';
          break;
        default:
          errorMessage = e.message ?? errorMessage;
      }
      emit(state.copyWith(
        isLoading: false,
        error: errorMessage,
      ));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        error: e.toString(),
      ));
    }
  }

  Future<void> logout() async {
    try {
      await _auth.signOut();
      _authBox.clear();
      emit(AuthState());
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> updateUserData(Map<String, dynamic> updates) async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        updates['updatedAt'] = FieldValue.serverTimestamp();
        await _firestore.collection('users').doc(user.uid).update(updates);
        
        // Update local state
        final updatedData = Map<String, dynamic>.from(state.userData ?? {});
        updatedData.addAll(updates);
        updatedData.remove('updatedAt'); // Remove FieldValue
        
        _authBox.put('userData', updatedData);
        
        emit(state.copyWith(userData: updatedData));
      }
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }
}
