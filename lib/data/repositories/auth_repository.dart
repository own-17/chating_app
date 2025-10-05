import 'dart:developer';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:youtube_messenger_app/data/models/user_model.dart';
import 'package:youtube_messenger_app/data/services/base_repository.dart';

class AuthRepository extends BaseRepository {
  // 🔹 Expose Firebase Auth state
  Stream<User?> get authStateChanges => auth.authStateChanges();

  // 🔹 Expose current logged-in Firebase user
  @override
  User? get currentUser => auth.currentUser;

  // 🔹 Signup method
  Future<UserModel> signUp({
    required String fullName,
    required String username,
    required String email,
    required String phoneNumber,
    required String password,
  }) async {
    try {
      final formattedPhoneNumber =
      phoneNumber.replaceAll(RegExp(r'\s+'), "").trim();

      final emailExists = await checkEmailExists(email);
      if (emailExists) {
        throw "An account with the same email already exists";
      }

      final phoneNumberExists = await checkPhoneExists(formattedPhoneNumber);
      if (phoneNumberExists) {
        throw "An account with the same phone already exists";
      }

      final userCredential = await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (userCredential.user == null) {
        throw "Failed to create user";
      }

      // Create user model and save in Firestore
      final user = UserModel(
        uid: userCredential.user!.uid,
        username: username,
        fullName: fullName,
        email: email,
        phoneNumber: formattedPhoneNumber,
      );

      await saveUserData(user);
      log("✅ User saved to Firestore with UID: ${user.uid}");

      return user;
    } catch (e) {
      log("❌ signUp error: $e");
      rethrow;
    }
  }

  // 🔹 Check if email exists
  Future<bool> checkEmailExists(String email) async {
    try {
      final methods = await auth.fetchSignInMethodsForEmail(email);
      return methods.isNotEmpty;
    } catch (e) {
      log("Error checking email: $e");
      return false;
    }
  }

  // 🔹 Check if phone exists
  Future<bool> checkPhoneExists(String phoneNumber) async {
    try {
      final formattedPhoneNumber =
      phoneNumber.replaceAll(RegExp(r'\s+'), "").trim();

      final querySnapshot = await firestore
          .collection("users")
          .where("phoneNumber", isEqualTo: formattedPhoneNumber)
          .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      log("Error checking phone: $e");
      return false;
    }
  }

  // 🔹 Sign In method
  Future<UserModel> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final userCredential = await auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (userCredential.user == null) {
        throw "User not found";
      }

      final userData = await getUserData(userCredential.user!.uid);
      return userData;
    } catch (e) {
      log("❌ signIn error: $e");
      rethrow;
    }
  }

  // 🔹 Save user to Firestore
  Future<void> saveUserData(UserModel user) async {
    try {
      await firestore.collection("users").doc(user.uid).set(user.toMap());
      log("✅ User saved to Firestore");
    } catch (e) {
      log("❌ Failed to save user: $e");
      throw "Failed to save user data";
    }
  }

  // 🔹 Sign Out
  Future<void> singOut() async {
    await auth.signOut();
    log("🔒 User signed out");
  }

  // 🔹 Get user data from Firestore
  Future<UserModel> getUserData(String uid) async {
    try {
      final doc = await firestore.collection("users").doc(uid).get();

      if (!doc.exists) {
        throw "User data not found";
      }

      log("✅ User fetched: ${doc.id}");
      return UserModel.fromFirestore(doc);
    } catch (e) {
      log("❌ getUserData error: $e");
      throw "Failed to fetch user data";
    }
  }
}
