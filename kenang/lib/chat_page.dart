import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController _messageController = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];
  List<Map<String, dynamic>> _tasks = [];
  String _prefsKey = 'submissions'; // will be updated per user

  @override
  void initState() {
    super.initState();
    _loadUserAndTasks();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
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
        _tasks = raw.map((s) => jsonDecode(s) as Map<String, dynamic>).toList();
      });
    }
  }

  void _shareToWhatsApp() {
    final lastBotMessage = _messages.lastWhere(
      (msg) => !msg['isUser'],
      orElse: () => {'text': 'Belum ada respons bot.'},
    )['text'];
    final url = 'whatsapp://send?text=${Uri.encodeComponent(lastBotMessage)}';
    launchUrl(Uri.parse(url));
  }

  void _sendMessage() async {
    final message = _messageController.text.trim();
    if (message.isEmpty) return;

    setState(() {
      _messages.add({'text': message, 'isUser': true});
    });
    _messageController.clear();

    // Reload tasks to get latest data
    await _loadTasks();

    // Simulate bot response
    Future.delayed(const Duration(seconds: 1), () {
      final response = _generateResponse(message);
      setState(() {
        _messages.add({'text': response, 'isUser': false});
      });
    });
  }

  String _generateResponse(String query) {
    final lowerQuery = query.toLowerCase();
    if (lowerQuery.contains('tugas') && lowerQuery.contains('hari ini')) {
      final today = DateTime.now().toIso8601String().split('T').first;
      final tasksToday = _tasks.where((task) {
        final deadline = task['deadline'] ?? '';
        return deadline.contains(today) || deadline.toLowerCase().contains('hari ini');
      }).toList();
      if (tasksToday.isEmpty) {
        return 'Tidak ada tugas yang deadline hari ini.';
      } else {
        String response = 'Tugas yang deadline hari ini:\n';
        for (var task in tasksToday) {
          response += '- ${task['nama']} (${task['npm']})\n';
        }
        return response.trim();
      }
    } else if (lowerQuery.contains('semua tugas') || lowerQuery.contains('list tugas')) {
      if (_tasks.isEmpty) {
        return 'Belum ada tugas yang diinput.';
      } else {
        String response = 'Daftar semua tugas:\n';
        for (var task in _tasks) {
          response += '- ${task['nama']} (${task['npm']}, Deadline: ${task['deadline']})\n';
        }
        return response.trim();
      }
    } else if (lowerQuery.contains('tugas') && lowerQuery.contains('besok')) {
      final tomorrow = DateTime.now().add(const Duration(days: 1)).toIso8601String().split('T').first;
      final tasksTomorrow = _tasks.where((task) {
        final deadline = task['alamat'] ?? '';
        return deadline.contains(tomorrow) || deadline.toLowerCase().contains('besok');
      }).toList();
      if (tasksTomorrow.isEmpty) {
        return 'Tidak ada tugas yang deadline besok.';
      } else {
        String response = 'Tugas yang deadline besok:\n';
        for (var task in tasksTomorrow) {
          response += '- ${task['nama']} (${task['npm']})\n';
        }
        return response.trim();
      }
    } else if (lowerQuery.contains('tugas')) {
      // Cari tugas berdasarkan nama mata kuliah
      final words = lowerQuery.split(' ');
      final possibleSubjects = words.where((word) => word.length > 2 && !['tugas', 'apa', 'untuk', 'dari', 'di'].contains(word)).toList();
      for (final subject in possibleSubjects) {
        final matchingTasks = _tasks.where((task) {
          final taskName = (task['nama'] ?? '').toLowerCase();
          return taskName.contains(subject);
        }).toList();
        if (matchingTasks.isNotEmpty) {
          String response = 'Tugas untuk mata kuliah yang mengandung "$subject":\n';
          for (var task in matchingTasks) {
            response += '- ${task['nama']} (${task['npm']}, Deadline: ${task['deadline']})\n';
          }
          return response.trim();
        }
      }
      return 'Tidak menemukan tugas untuk mata kuliah tersebut. Coba sebutkan nama mata kuliah yang tepat.';
    } else {
      return 'Maaf, saya tidak mengerti pertanyaan Anda. Coba tanyakan "tugas hari ini", "semua tugas", "tugas besok", atau "tugas [nama mata kuliah]".';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chat Tugas'),
        backgroundColor: Colors.green, // Mirip WhatsApp
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              reverse: true,
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[_messages.length - 1 - index];
                final isUser = message['isUser'] as bool;
                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isUser ? Colors.blue : Colors.grey[300],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      message['text'],
                      style: TextStyle(color: isUser ? Colors.white : Colors.black),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        decoration: const InputDecoration(
                          hintText: 'Tanyakan tentang tugas...',
                          border: OutlineInputBorder(),
                        ),
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.send),
                      onPressed: _sendMessage,
                    ),
                  ],
                ),
                if (_messages.isNotEmpty && _messages.any((msg) => !msg['isUser']))
                  ElevatedButton.icon(
                    onPressed: _shareToWhatsApp,
                    icon: const Icon(Icons.share),
                    label: const Text('Kirim ke WhatsApp'),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}