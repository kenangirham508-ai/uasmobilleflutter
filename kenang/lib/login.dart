import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kenang/db_helper.dart';
import 'package:flutter/foundation.dart' show kIsWeb;


class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _userController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passController = TextEditingController();

  @override
  void dispose() {
    _userController.dispose();
    _emailController.dispose();
    _passController.dispose();
    super.dispose();
  }

  Future<void> _doLogin() async {
    final user = _userController.text.trim();
    final email = _emailController.text.trim();
    final pass = _passController.text;
    if (user.isEmpty || email.isEmpty || pass.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Masukkan nama pengguna, email, dan kata sandi')));
      return;
    }

    // hash password with SHA-256
    final hashed = sha256.convert(utf8.encode(pass)).toString();

    final prefs = await SharedPreferences.getInstance();
    if (kIsWeb) {
      // check if user exists in SharedPreferences
      final key = 'web_user_${user.toLowerCase()}';
      final stored = prefs.getString(key);
      if (stored != null) {
        final userData = jsonDecode(stored) as Map<String, dynamic>;
        if (userData['password'] == hashed && userData['email'] == email) {
          await prefs.setString('current_user_username', user.toLowerCase());
          if (!mounted) return;
          Navigator.of(context).pushReplacementNamed('/home');
          return;
        } else {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kata sandi atau email salah')));
          return;
        }
      } else {
        // new user, save
        await prefs.setString(key, jsonEncode({'username': user, 'email': email, 'password': hashed}));
        await prefs.setString('current_user_username', user.toLowerCase());
      }
    } else {
      // check in sqlite
      final db = DBHelper();
      final existing = await db.getUserByUsername(user.toLowerCase());
      if (existing != null) {
        if (existing['password'] == hashed && existing['email'] == email) {
          await prefs.setInt('current_user_id', existing['id']);
          if (!mounted) return;
          Navigator.of(context).pushReplacementNamed('/home');
          return;
        } else {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kata sandi atau email salah')));
          return;
        }
      } else {
        // new user, insert
        final id = await db.insertOrUpdateUser({'username': user, 'email': email, 'password': hashed});
        await prefs.setInt('current_user_id', id);
      }
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed('/home');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [Theme.of(context).colorScheme.primary, Theme.of(context).colorScheme.secondary]),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: const [
                      Text('TaskUp', style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                      SizedBox(height: 6),
                      Text('manajemen tugasku', style: TextStyle(color: Colors.white70)),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                TextField(controller: _userController, decoration: const InputDecoration(labelText: 'Nama Pengguna', prefixIcon: Icon(Icons.person))),
                const SizedBox(height: 12),
                TextField(controller: _emailController, decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.email)), keyboardType: TextInputType.emailAddress),
                const SizedBox(height: 12),
                TextField(controller: _passController, decoration: const InputDecoration(labelText: 'Kata Sandi', prefixIcon: Icon(Icons.lock)), obscureText: true),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(onPressed: _doLogin, child: const Text('Masuk')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
