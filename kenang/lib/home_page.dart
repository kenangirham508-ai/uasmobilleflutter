import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:html' as html;

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Map<String, dynamic>> _items = [];
  String _prefsKey = 'submissions';

  @override
  void initState() {
    super.initState();
    _loadUserAndTasks();
  }

  Future<void> _loadUserAndTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final username = prefs.getString('current_user_username');
    if (username != null) {
      _prefsKey = 'submissions_$username';
    }
    await _loadTasks();
  }

  Future<void> _loadTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? raw = prefs.getStringList(_prefsKey);
    if (raw != null) {
      setState(() {
        _items = raw.map((s) => jsonDecode(s) as Map<String, dynamic>).toList();
      });
    }
  }

  void _viewPdf(String base64, String name) {
    final dataUrl = 'data:application/pdf;base64,$base64';
    html.window.open(dataUrl, '_blank');
  }

  void _downloadPdf(String base64, String name) {
    final bytes = base64Decode(base64);
    final blob = html.Blob([bytes]);
    final url = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.AnchorElement(href: url)
      ..target = 'blank'
      ..download = name;
    anchor.click();
    html.Url.revokeObjectUrl(url);
  }

  void _sendReminderEmail() {
    final now = DateTime.now();
    final upcomingTasks = _items.where((task) {
      final deadlineStr = task['deadline'] ?? '';
      if (deadlineStr.isEmpty) return false;
      try {
        final deadline = DateTime.parse(deadlineStr);
        final diff = deadline.difference(now).inDays;
        return diff >= 0 && diff <= 3; // deadline dalam 3 hari
      } catch (e) {
        return false;
      }
    }).toList();

    if (upcomingTasks.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tidak ada tugas dengan deadline dekat')));
      return;
    }

    String body = 'Tugas dengan deadline dekat:\n\n';
    for (var task in upcomingTasks) {
      body += '- ${task['nama']} (Deadline: ${task['deadline']})\n';
    }
    body += '\n\nDari aplikasi TaskUp';

    final mailto = 'mailto:?subject=Reminder Tugas Deadline&body=${Uri.encodeComponent(body)}';
    launchUrl(Uri.parse(mailto));
  }

  void _showDetail(Map<String, dynamic> item) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Detail Tugas'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Nama Mata Kuliah: ${item['nama'] ?? '-'}'),
            Text('Deadline Tugas: ${item['deadline'] ?? '-'}'),
            Text('Jenis Tugas: ${item['npm'] ?? '-'}'),
            Text('Kelas: ${item['kelas'] ?? '-'}'),
            Text('Prodi: ${item['prodi'] ?? '-'}'),
            Text('Waktu dibuat: ${item['createdAt'] ?? '-'}'),
            if (item['pdfName'] != null) ...[
              const SizedBox(height: 8),
              Text('PDF: ${item['pdfName']}'),
              Row(
                children: [
                  TextButton(
                    onPressed: () => _viewPdf(item['pdfBase64'], item['pdfName']),
                    child: const Text('View PDF'),
                  ),
                  TextButton(
                    onPressed: () => _downloadPdf(item['pdfBase64'], item['pdfName']),
                    child: const Text('Download PDF'),
                  ),
                ],
              ),
            ],
          ],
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
      appBar: AppBar(
        title: const Text('Daftar Tugas'),
        actions: [
          IconButton(
            icon: const Icon(Icons.email),
            onPressed: _sendReminderEmail,
            tooltip: 'Kirim Reminder Email',
          ),
        ],
      ),
      body: _items.isEmpty
          ? const Center(child: Text('Belum ada tugas'))
          : ListView.builder(
              itemCount: _items.length,
              itemBuilder: (context, index) {
                final item = _items[index];
                final now = DateTime.now();
                bool isUrgent = false;
                try {
                  final deadlineStr = item['deadline'] ?? '';
                  if (deadlineStr.isNotEmpty) {
                    final deadline = DateTime.parse(deadlineStr);
                    final diff = deadline.difference(now).inDays;
                    isUrgent = diff >= 0 && diff <= 3;
                  }
                } catch (e) {
                  // ignore
                }
                return Card(
                  color: isUrgent ? Colors.red.shade100 : null,
                  child: ListTile(
                    title: Text(item['nama'] ?? '-'),
                    subtitle: Text('Deadline: ${item['deadline'] ?? '-'} • Jenis: ${item['npm'] ?? '-'}'),
                    onTap: () => _showDetail(item),
                  ),
                );
              },
            ),
    );
  }
}