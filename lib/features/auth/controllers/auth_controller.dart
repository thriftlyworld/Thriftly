import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthController extends ChangeNotifier {
  final SupabaseClient _client = Supabase.instance.client;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  User? get currentUser => _client.auth.currentUser;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  // ---------------- EMAIL SIGN UP ----------------
  Future<void> signUpWithEmail({
  required String email,
  required String password,
  required String whatsapp,
  Map<String, dynamic>? data, 
}) async {
  try {
    _setLoading(true);

    // We pass whatsapp and location in the 'data' map. 
    // Our new SQL Trigger picks these up automatically!
    await _client.auth.signUp(
      email: email,
      password: password,
      data: {
        'whatsapp': whatsapp,
        'location': data?['location'] ?? 'Unknown',
      },
    );

  } catch (e) {
    debugPrint("Signup Error: $e");
    rethrow;
  } finally {
    _setLoading(false);
  }
}

  // ---------------- EMAIL LOGIN ----------------
  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      _setLoading(true);
      await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // ---------------- FORGOT PASSWORD ----------------
  Future<void> sendPasswordReset(String email) async {
    try {
      _setLoading(true);
      await _client.auth.resetPasswordForEmail(email);
    } catch (e) {
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
    notifyListeners();
  }
}