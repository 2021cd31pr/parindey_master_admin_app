import 'package:flutter/material.dart';
import '../services/api_service.dart';

class AboutUsEditorScreen extends StatefulWidget {
  const AboutUsEditorScreen({super.key});

  @override
  State<AboutUsEditorScreen> createState() => _AboutUsEditorScreenState();
}

class _AboutUsEditorScreenState extends State<AboutUsEditorScreen> {
  final _api = ApiService();
  final _title = TextEditingController();
  final _body = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await _api.fetchAboutUs();
      if (!mounted) return;
      _title.text = data['title'] ?? '';
      _body.text = data['body'] ?? '';
      setState(() { _loading = false; _error = null; });
    } catch (e) {
      if (mounted) setState(() { _loading = false; _error = e.toString(); });
    }
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty || _body.text.trim().isEmpty) {
      setState(() => _error = 'Enter a title and description.');
      return;
    }
    setState(() { _saving = true; _error = null; });
    try {
      await _api.saveAboutUs(_title.text.trim(), _body.text.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('About Us updated')));
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _loading
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('About Us', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 16),
                TextField(controller: _title, maxLength: 120, decoration: const InputDecoration(labelText: 'Title')),
                const SizedBox(height: 12),
                TextField(controller: _body, maxLines: 12, decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder())),
                if (_error != null) Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(_error!, style: const TextStyle(color: Colors.red)),
                ),
                const SizedBox(height: 16),
                ElevatedButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Saving...' : 'Save About Us')),
              ],
            ),
          );
  }
}
