import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:typed_data';
import 'package:url_launcher/url_launcher.dart';
import 'dart:html' as html;

class HalamanUtama extends StatefulWidget {
  const HalamanUtama({super.key});

  @override
  State<HalamanUtama> createState() => _HalamanUtamaState();
}

class _HalamanUtamaState extends State<HalamanUtama> {
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _npmController = TextEditingController();

  final List<String> _prodiList = ['Informatika', 'Mesin', 'Sipil', 'Arsitek'];
  final List<String> _kelasList = ['A', 'B', 'C', 'D', 'E'];

  String? _selectedKelas;
  String? _selectedProdi;
  // gender field removed per user request

  List<Map<String, dynamic>> _items = [];
  String _prefsKey = 'submissions'; // will be updated per user
  int? _editingIndex;
  String? _pdfBase64;
  String? _pdfName;
  DateTime? _selectedDeadline;

  @override
  void initState() {
    super.initState();
    _loadUserAndTasks();
  }

  @override
  void dispose() {
    _namaController.dispose();
    _npmController.dispose();
    super.dispose();
  }

  Future<void> _loadUserAndTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final username = prefs.getString('current_user_username');
    if (username != null) {
      _prefsKey = 'submissions_$username';
    }
    await _loadSaved();
  }

  Future<void> _loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? raw = prefs.getStringList(_prefsKey);
    if (raw != null) {
      if (!mounted) return;
      setState(() {
        _items = raw.map((s) => jsonDecode(s) as Map<String, dynamic>).toList();
      });
    }
  }

  Future<void> _saveAll() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> raw = _items.map((m) => jsonEncode(m)).toList();
    await prefs.setStringList(_prefsKey, raw);
  }

  void _addOrUpdateItem() {
    final nama = _namaController.text.trim();
    final npm = _npmController.text.trim();
    if (nama.isEmpty || npm.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nama Mata Kuliah dan Jenis Tugas wajib diisi')));
      return;
    }

    if (_editingIndex == null) {
      final item = {
        'nama': nama,
        'deadline': _selectedDeadline?.toIso8601String().split('T').first ?? '',
        'npm': npm,
        'kelas': _selectedKelas ?? '-',
        'prodi': _selectedProdi ?? '-',
        'createdAt': DateTime.now().toIso8601String(),
        'pdfBase64': _pdfBase64,
        'pdfName': _pdfName,
      };
      setState(() => _items.insert(0, item));
      _saveAll();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Data berhasil ditambahkan')));
    } else {
      final index = _editingIndex!;
      final oldCreatedAt = _items[index]['createdAt'] as String?;
      final updated = {
        'nama': nama,
        'deadline': _selectedDeadline?.toIso8601String().split('T').first ?? '',
        'npm': npm,
        'kelas': _selectedKelas ?? '-',
        'prodi': _selectedProdi ?? '-',
        'createdAt': oldCreatedAt ?? DateTime.now().toIso8601String(),
        'updatedAt': DateTime.now().toIso8601String(),
        'pdfBase64': _pdfBase64,
        'pdfName': _pdfName,
      };
      setState(() {
        _items[index] = updated;
        _editingIndex = null;
      });
      _saveAll();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Data berhasil diperbarui')));
    }
    _clearForm();
  }

  Future<void> _removeItem(int index) async {
    setState(() => _items.removeAt(index));
    await _saveAll();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Data dihapus')));
  }

  void _startEdit(int index) {
    final item = _items[index];
    setState(() {
      _editingIndex = index;
      _namaController.text = item['nama'] ?? '';
      _npmController.text = item['npm'] ?? '';
      _selectedKelas = item['kelas'] as String?;
      _selectedProdi = item['prodi'] as String?;
      _pdfBase64 = item['pdfBase64'] as String?;
      _pdfName = item['pdfName'] as String?;
      try {
        final deadlineStr = item['deadline'] ?? '';
        if (deadlineStr.isNotEmpty) {
          _selectedDeadline = DateTime.parse(deadlineStr);
        }
      } catch (e) {
        _selectedDeadline = null;
      }
      // gender removed
    });
  }

  void _clearForm() {
    _namaController.clear();
    _npmController.clear();
    setState(() {
      _selectedKelas = null;
      _selectedProdi = null;
      // gender removed
      _editingIndex = null;
      _pdfBase64 = null;
      _pdfName = null;
      _selectedDeadline = null;
    });
  }

  Future<void> _selectDeadline(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDeadline ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != _selectedDeadline) {
      setState(() {
        _selectedDeadline = picked;
      });
    }
  }

  Future<void> _pickPdf() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (result != null && result.files.isNotEmpty) {
      final file = result.files.first;
      final bytes = file.bytes;
      if (bytes != null) {
        setState(() {
          _pdfBase64 = base64Encode(bytes);
          _pdfName = file.name;
        });
      }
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

  void _showDetail(Map<String, dynamic> item, int index) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Detail'),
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
            Text('Waktu diperbarui: ${item['updatedAt'] ?? '-'}'),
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
          TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _startEdit(index);
              },
              child: const Text('Edit')),
          TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _removeItem(index);
              },
              child: const Text('Hapus')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color1 = Theme.of(context).colorScheme.primary;
    final color2 = Theme.of(context).colorScheme.secondary;
    return Scaffold(
      appBar: AppBar(title: const Text('Beranda')),
      body: SafeArea(
        child: Column(
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 450),
              builder: (context, value, child) => Opacity(opacity: value, child: Transform.translate(offset: Offset(0, 20 * (1 - value)), child: child)),
              child: Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(gradient: LinearGradient(colors: [color1, color2]), borderRadius: BorderRadius.circular(12)),
                child: Row(children: const [Icon(Icons.dashboard, color: Colors.white, size: 32), SizedBox(width: 12), Expanded(child: Text('Selamat Datang', style: TextStyle(color: Colors.white))) ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(children: [
                    TextField(controller: _namaController, decoration: const InputDecoration(labelText: 'Nama Mata Kuliah', prefixIcon: Icon(Icons.book))),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () => _selectDeadline(context),
                      child: AbsorbPointer(
                        child: TextField(
                          decoration: InputDecoration(
                            labelText: 'Deadline Tugas',
                            prefixIcon: const Icon(Icons.calendar_today),
                            hintText: _selectedDeadline == null ? 'Pilih tanggal' : '${_selectedDeadline!.toLocal()}'.split(' ')[0],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(controller: _npmController, decoration: const InputDecoration(labelText: 'Jenis Tugas', prefixIcon: Icon(Icons.task)), keyboardType: TextInputType.text),
                    const SizedBox(height: 8),
                    Row(children: [
                      Expanded(child: DropdownButtonFormField<String>(initialValue: _selectedProdi, items: _prodiList.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(), onChanged: (v) => setState(() => _selectedProdi = v), decoration: const InputDecoration(labelText: 'Prodi'))),
                      const SizedBox(width: 8),
                      Expanded(child: DropdownButtonFormField<String>(initialValue: _selectedKelas, items: _kelasList.map((k) => DropdownMenuItem(value: k, child: Text(k))).toList(), onChanged: (v) => setState(() => _selectedKelas = v), decoration: const InputDecoration(labelText: 'Kelas'))),
                    ]),
                    const SizedBox(height: 8),
                    // Jenis Kelamin removed
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: _pickPdf,
                      icon: const Icon(Icons.attach_file),
                      label: Text(_pdfName == null ? 'Pilih File PDF' : 'PDF Dipilih: $_pdfName'),
                    ),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(child: ElevatedButton.icon(onPressed: _addOrUpdateItem, icon: Icon(_editingIndex == null ? Icons.add : Icons.save), label: Text(_editingIndex == null ? 'Tambah' : 'Update'))),
                      if (_editingIndex != null) ...[const SizedBox(width: 8), ElevatedButton(onPressed: _clearForm, style: ElevatedButton.styleFrom(backgroundColor: Colors.grey), child: const Text('Batal'))]
                    ])
                  ]),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _items.isEmpty
                    ? Center(child: Text('Belum ada data', style: Theme.of(context).textTheme.bodyLarge))
                    : ListView.separated(
                        itemCount: _items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final item = _items[index];
                          final name = item['nama'] as String? ?? '-';
                          final jenis = item['npm'] as String? ?? '-';
                          final deadline = item['deadline'] as String? ?? '-';
                          final prodi = item['prodi'] as String? ?? '-';
                          final kelas = item['kelas'] as String? ?? '-';
                          final created = item['createdAt'] as String? ?? '';

                          return Dismissible(
                            key: Key(item['createdAt'] ?? index.toString()),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              padding: const EdgeInsets.only(right: 20),
                              alignment: Alignment.centerRight,
                              decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(8)),
                              child: const Icon(Icons.delete, color: Colors.white),
                            ),
                            onDismissed: (_) => _removeItem(index),
                            child: Card(
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              child: ListTile(
                                onTap: () => _showDetail(item, index),
                                leading: CircleAvatar(child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?')),
                                title: Text(name),
                                subtitle: Text('Jenis: $jenis • Deadline: $deadline\n$prodi • Kls $kelas'),
                                isThreeLine: true,
                                trailing: Text(created.isNotEmpty ? created.split('T').first : ''),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            )
          ],
        ),
      ),
    );
  }
}
