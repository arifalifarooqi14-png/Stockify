import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/db_helper.dart';
import '../models/user.dart';

class AuthProvider with ChangeNotifier {
  bool _isLoggedIn = false;
  bool _isLoading = true;
  String _userName = '';
  String _userEmail = '';

  bool get isLoggedIn => _isLoggedIn;
  bool get isLoading => _isLoading;
  String get userName => _userName;
  String get userEmail => _userEmail;

  AuthProvider() {
    checkLoginStatus();
  }

  Future<void> checkLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    _isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
    if (_isLoggedIn) {
      _userName = prefs.getString('userName') ?? 'User';
      _userEmail = prefs.getString('userEmail') ?? '';
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<bool> login(String email, String password, bool rememberMe) async {
    _isLoading = true;
    notifyListeners();

    // Query database for user
    final dbHelper = DatabaseHelper.instance;
    final user = await dbHelper.authenticateUser(email, password);

    if (user != null) {
      _isLoggedIn = true;
      _userName = user.fullName;
      _userEmail = user.email;
      
      if (rememberMe) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('isLoggedIn', true);
        await prefs.setString('userName', _userName);
        await prefs.setString('userEmail', _userEmail);
      }
      
      _isLoading = false;
      notifyListeners();
      return true;
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<String?> signUp(String fullName, String email, String password) async {
    _isLoading = true;
    notifyListeners();

    final dbHelper = DatabaseHelper.instance;

    // Check if email already exists
    bool exists = await dbHelper.checkEmailExists(email);
    if (exists) {
      _isLoading = false;
      notifyListeners();
      return "Email is already registered.";
    }

    // Insert new user
    final newUser = User(
      fullName: fullName,
      email: email,
      password: password,
      createdAt: DateTime.now().toIso8601String(),
    );

    await dbHelper.insertUser(newUser);

    // Auto-login after successful registration
    _isLoggedIn = true;
    _userName = fullName;
    _userEmail = email;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', true);
    await prefs.setString('userName', _userName);
    await prefs.setString('userEmail', _userEmail);

    _isLoading = false;
    notifyListeners();
    return null; // Return null if success
  }

  Future<void> logout() async {
    _isLoggedIn = false;
    _userName = '';
    _userEmail = '';
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', false);
    await prefs.remove('userName');
    await prefs.remove('userEmail');
  }
}
