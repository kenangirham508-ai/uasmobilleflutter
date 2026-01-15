import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kenang/db_helper.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class HalamanProfil extends StatefulWidget {
  const HalamanProfil({super.key});

  @override
  State<HalamanProfil> createState() => _HalamanProfilState();
}

class _HalamanProfilState extends State<HalamanProfil> {
  String _username = 'Nama Pengguna';
  String _email = 'kontak@example.com';
  List<Map<String, dynamic>> _tasks = [];
  String _prefsKey = 'submissions';

  Future<void> _launchUrl(Uri uri) async {
    if (!await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    )) {
      throw 'Tidak dapat membuka ${uri.toString()}';
    }
  }

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt('current_user_id');
    if (id != null) {
      final db = DBHelper();
      final user = await db.getUserById(id);
      if (user == null) return;
      if (!mounted) return;
      setState(() {
        _username = user['username'] ?? _username;
        _email = user['email'] ?? _email;
      });
      await _loadTasks();
      return;
    }

    // Fallback for web: load user stored in SharedPreferences
    final usernameKey = prefs.getString('current_user_username');
    if (usernameKey != null) {
      _prefsKey = 'submissions_$usernameKey';
      final stored = prefs.getString('web_user_${usernameKey.toLowerCase()}');
      if (stored != null) {
        final user = jsonDecode(stored) as Map<String, dynamic>;
        if (!mounted) return;
        setState(() {
          _username = user['username'] ?? _username;
          _email = user['email'] ?? _email;
        });
      }
      await _loadTasks();
    }
  }

  Future<void> _loadTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? raw = prefs.getStringList(_prefsKey);
    if (raw != null) {
      if (!mounted) return;
      setState(() {
        _tasks = raw.map((s) => jsonDecode(s) as Map<String, dynamic>).toList();
      });
    }
  }

  Future<void> _editProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final usernameController = TextEditingController(text: _username);
    final emailController = TextEditingController(text: _email);

    // ignore: use_build_context_synchronously
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
          title: const Text('Edit Profil'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: usernameController, decoration: const InputDecoration(labelText: 'Nama Pengguna')),
              const SizedBox(height: 8),
              TextField(controller: emailController, decoration: const InputDecoration(labelText: 'Email')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Batal')),
            TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Simpan')),
          ],
        ));

      if (!mounted) return;
      if (ok != true) return;
    final newUsername = usernameController.text.trim();
    final newEmail = emailController.text.trim();
    if (newUsername.isEmpty || newEmail.isEmpty) return;

    if (kIsWeb) {
      final oldKey = prefs.getString('current_user_username');
      if (oldKey != null) {
        await prefs.remove('web_user_${oldKey.toLowerCase()}');
      }
      await prefs.setString('web_user_${newUsername.toLowerCase()}', jsonEncode({'username': newUsername, 'email': newEmail}));
      await prefs.setString('current_user_username', newUsername.toLowerCase());
      if (!mounted) return;
      setState(() {
        _username = newUsername;
        _email = newEmail;
      });
      return;
    }

    final id = prefs.getInt('current_user_id');
    if (id == null) return;
    final db = DBHelper();
    await db.updateUserById(id, {'username': newUsername, 'email': newEmail});
    if (!mounted) return;
    setState(() {
      _username = newUsername;
      _email = newEmail;
    });
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('current_user_id');
    await prefs.remove('current_user_username');
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed('/');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Halaman Profil"),
        backgroundColor: Theme.of(context).colorScheme.primary,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Color.fromRGBO(0, 0, 0, 0.05),
                    blurRadius: 8,
                    offset: Offset(0, 4),
                  )
                ],
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    child: const Icon(Icons.person, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_username, style: const TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(_email, style: const TextStyle(color: Colors.grey)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            ElevatedButton.icon(
              icon: const Icon(Icons.phone),
              label: const Text("Hubungi Kami"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green.shade600,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: () {
                _launchUrl(Uri.parse("tel:081234567890"));
              },
            ),

            const SizedBox(height: 12),

            ElevatedButton.icon(
              icon: const Icon(Icons.chat),
              label: const Text("Chat via WhatsApp"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal.shade600,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: () {
                _launchUrl(Uri.parse("https://wa.me/6281234567890"));
              },
            ),

            const SizedBox(height: 12),

            ElevatedButton.icon(
              icon: const Icon(Icons.email),
              label: const Text("Kirim Email"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo.shade600,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: () {
                _launchUrl(
                  Uri(
                    scheme: 'mailto',
                    path: _email,
                    queryParameters: {
                      'subject': 'Halo',
                      'body': 'Ini pesan dari aplikasi Flutter',
                    },
                  ),
                );
              },
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.edit),
                    label: const Text('Edit Profil'),
                    onPressed: _editProfile,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.logout),
                    label: const Text('Logout'),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade600),
                    onPressed: _logout,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text('Daftar Tugas Anda', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Expanded(
              child: _tasks.isEmpty
                  ? const Center(child: Text('Belum ada tugas'))
                  : ListView.builder(
                      itemCount: _tasks.length,
                      itemBuilder: (context, index) {
                        final task = _tasks[index];
                        return Card(
                          child: ListTile(
                            title: Text(task['nama'] ?? '-'),
                            subtitle: Text('Deadline: ${task['deadline'] ?? '-'} • Jenis: ${task['npm'] ?? '-'}'),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
