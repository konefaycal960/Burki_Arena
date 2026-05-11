import 'package:flutter/material.dart';
import '../models/user.dart';
import '../database/supabase_helper.dart';

class UserProvider extends ChangeNotifier {
  AppUser? _currentUser;
  final SupabaseHelper _supabaseHelper = SupabaseHelper();

  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  Future<void> loadUserFromSupabase() async {
    _currentUser = await _supabaseHelper.getCurrentUser();
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    try {
      _currentUser = await _supabaseHelper.signInUser(email, password);
      notifyListeners();
      return _currentUser != null;
    } catch (e) {
      print('❌ Erreur login: $e');
      return false;
    }
  }

  Future<void> register(AppUser user, String email, String password) async {
    try {
      print('🔄 Début inscription...');
      print('📧 Email: $email');
      print('👤 Nom: ${user.firstName} ${user.lastName}');

      _currentUser = await _supabaseHelper.signUpUser(
        email: email,
        password: password,
        firstName: user.firstName,
        lastName: user.lastName,
        phoneNumber: user.phoneNumber,
        sport: user.sport,
        birthDate: user.birthDate,
        city: user.city,
        region: user.region,
        profileImagePath: user.profileImagePath,
      );

      print('✅ Inscription réussie: ${_currentUser?.id}');
      notifyListeners();
    } catch (e) {
      print('❌ Erreur register: $e');
      rethrow;
    }
  }

  // ✅ CORRIGÉ — sauvegarde dans Supabase PUIS recharge depuis Supabase
  Future<void> updateProfile(AppUser updatedUser) async {
    try {
      print('🔄 Sauvegarde profil...');

      // 1. Sauvegarder dans Supabase
      await _supabaseHelper.updateUser(updatedUser);

      // 2. Recharger depuis Supabase pour avoir les vraies données
      final freshUser = await _supabaseHelper.getCurrentUser();
      if (freshUser != null) {
        _currentUser = freshUser;
        print('✅ Profil rechargé depuis Supabase');
      } else {
        // Fallback: utiliser les données locales
        _currentUser = updatedUser;
      }

      notifyListeners();
    } catch (e) {
      print('❌ Erreur updateProfile: $e');
      rethrow;
    }
  }

  Future<void> logout() async {
    await _supabaseHelper.signOut();
    _currentUser = null;
    notifyListeners();
  }
}
