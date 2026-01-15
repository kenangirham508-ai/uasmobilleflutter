import 'package:floating_navbar/floating_navbar.dart';
import 'package:floating_navbar/floating_navbar_item.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kenang/beranda.dart';
import 'package:kenang/profil.dart';
import 'package:kenang/login.dart';
import 'package:kenang/chat_page.dart';
import 'package:kenang/home_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TaskUp',
      initialRoute: '/',
      routes: {
        '/': (ctx) => const LoginPage(),
        '/home': (ctx) => const AppHome(),
      },
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        primaryColor: Colors.indigo,
        scaffoldBackgroundColor: Colors.grey[50],
        visualDensity: VisualDensity.adaptivePlatformDensity,
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Colors.indigo.shade700,
          elevation: 1,
          titleTextStyle: TextStyle(
            color: Colors.indigo.shade800,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
          iconTheme: IconThemeData(color: Colors.indigo.shade700),
        ),
        textTheme: GoogleFonts.interTextTheme(),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.indigo,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        // keep default Card/ListTile types to avoid SDK mismatches; styling applied per-widget
        
      ),
      // initial route is the login page; main app shell is provided at '/home'
    );
  }
}

// HomePage removed per user request. Use `MyPage` as placeholder for Telepon/Saldo tabs.

class MyPage extends StatefulWidget {
  const MyPage({super.key});

  @override
  State<MyPage> createState() => _MyPageState();
}

class _MyPageState extends State<MyPage> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _items = [];
  List<Map<String, dynamic>> _filtered = [];
  static const String _prefsKey = 'submissions';

  @override
  void initState() {
    super.initState();
    _loadSaved();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? raw = prefs.getStringList(_prefsKey);
    final List<Map<String, dynamic>> parsed = raw == null
        ? []
        : raw.map((s) => jsonDecode(s) as Map<String, dynamic>).toList();
    if (!mounted) return;
    setState(() {
      _items = parsed;
      _filtered = List.from(_items);
    });
  }

  Future<void> _saveAll() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> raw = _items.map((m) => jsonEncode(m)).toList();
    await prefs.setStringList(_prefsKey, raw);
  }

  void _onSearchChanged() {
    final q = _searchController.text.trim().toLowerCase();
    if (q.isEmpty) {
      setState(() => _filtered = List.from(_items));
      return;
    }
    setState(() {
      _filtered = _items.where((m) {
        final nama = (m['nama'] ?? '').toString().toLowerCase();
        final jenis = (m['npm'] ?? '').toString().toLowerCase();
        final deadline = (m['deadline'] ?? '').toString().toLowerCase();
        final prodi = (m['prodi'] ?? '').toString().toLowerCase();
        final kelas = (m['kelas'] ?? '').toString().toLowerCase();
        return nama.contains(q) || jenis.contains(q) || deadline.contains(q) || prodi.contains(q) || kelas.contains(q);
      }).toList();
    });
  }

  Future<void> _confirmDelete(int index) async {
    final item = _filtered[index];
    final globalIndex = _items.indexWhere((m) => m['createdAt'] == item['createdAt']);
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
          title: const Text('Hapus data'),
          content: const Text('Yakin ingin menghapus data ini?'),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Batal')),
            TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Hapus')),
          ],
        ));
    if (ok != true) return;
    if (globalIndex != -1) {
      _items.removeAt(globalIndex);
      await _saveAll();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Data dihapus')));
      await _loadSaved();
    }
  }

  void _showDetail(Map<String, dynamic> item) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Detail'),
        content: Text(
          'Nama Mata Kuliah: ${item['nama'] ?? '-'}\n'
          'Deadline Tugas: ${item['deadline'] ?? '-'}\n'
          'Jenis Tugas: ${item['npm'] ?? '-'}\n'
          'Kelas: ${item['kelas'] ?? '-'}\n'
          'Prodi: ${item['prodi'] ?? '-'}\n'
          'Waktu dibuat: ${item['createdAt'] ?? '-'}\n'
          'Waktu diperbarui: ${item['updatedAt'] ?? '-'}',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Tutup')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: _searchController,
                decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Cari tugas (nama, jenis, deadline, prodi, kelas)'),
              ),
            ),
            Expanded(
              child: _filtered.isEmpty
                  ? Center(child: Text(_items.isEmpty ? 'Belum ada data' : 'Tidak ada hasil pencarian', style: Theme.of(context).textTheme.bodyLarge))
                  : ListView.separated(
                      itemCount: _filtered.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final item = _filtered[index];
                        final name = item['nama'] as String? ?? '-';
                        final jenis = item['npm'] as String? ?? '-';
                        final deadline = item['deadline'] as String? ?? '-';
                        final prodi = item['prodi'] as String? ?? '-';
                        final kelas = item['kelas'] as String? ?? '-';
                        return ListTile(
                          onTap: () => _showDetail(item),
                          title: Text(name),
                          subtitle: Text('Jenis: $jenis • Deadline: $deadline\n$prodi • Kls $kelas'),
                          isThreeLine: true,
                          trailing: IconButton(icon: const Icon(Icons.delete), onPressed: () => _confirmDelete(index)),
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

class AppHome extends StatelessWidget {
  const AppHome({super.key});

  @override
  Widget build(BuildContext context) {
    return FloatingNavBar(
      resizeToAvoidBottomInset: false,
      // subtle elevated white nav so it reads as part of the modern UI
      color: Color.fromRGBO(255, 255, 255, 0.98),
      items: [
        FloatingNavBarItem(
          iconData: Icons.phone,
          title: 'Daftar Tugas',
          page: HomePage(),
        ),
        FloatingNavBarItem(
          iconData: Icons.message,
          title: 'Input Tugas',
          page: HalamanUtama(),
        ),
          FloatingNavBarItem(
          iconData: Icons.wallet,
          title: 'Saldo',
          page: ChatPage(),
        ),
        FloatingNavBarItem(
          iconData: Icons.account_circle,
          title: 'Account',
          page: HalamanProfil(),
        )
      ],
      selectedIconColor: Colors.indigo,
      unselectedIconColor: Colors.grey.shade600,
      hapticFeedback: true,
      horizontalPadding: 20,
    );
  }
}