import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AthirProfilePage extends StatefulWidget {
  const AthirProfilePage({super.key});
  @override
  State<AthirProfilePage> createState() => _AthirProfilePageState();
}

class _AthirProfilePageState extends State<AthirProfilePage> {
  final _client = Supabase.instance.client;
  final _name = TextEditingController();
  final _bio = TextEditingController();
  bool _loading = true, _saving = false;
  String? _error;
  String get _uid => _client.auth.currentUser!.id;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final row = await _client.from('lumia_profiles')
          .select('display_name,bio')
          .eq('user_id', _uid).maybeSingle();
      if (!mounted) return;
      _name.text = (row?['display_name'] ?? '').toString();
      _bio.text = (row?['bio'] ?? '').toString();
      setState(() { _loading = false; _error = null; });
    } catch (_) {
      if (mounted) setState(() { _loading = false; _error = 'تعذر تحميل الملف الشخصي.'; });
    }
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.length < 2) {
      setState(() => _error = 'اكتب اسمًا من حرفين على الأقل.');
      return;
    }
    setState(() { _saving = true; _error = null; });
    try {
      await _client.from('lumia_profiles').upsert({
        'user_id': _uid,
        'display_name': name,
        'bio': _bio.text.trim(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'user_id');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حفظ الملف الشخصي.')));
    } catch (_) {
      if (mounted) setState(() => _error = 'لم يتم الحفظ. تحقق من صلاحيات الملف الشخصي والاتصال.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() { _name.dispose(); _bio.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final email = _client.auth.currentUser?.email ?? '';
    if (_loading) return const Center(child: CircularProgressIndicator());
    return ListView(padding: const EdgeInsets.all(20), children: [
      const CircleAvatar(radius: 42, child: Icon(Icons.person, size: 48)),
      const SizedBox(height: 12),
      Center(child: Text(email, textDirection: TextDirection.ltr)),
      const SizedBox(height: 22),
      TextField(controller: _name, textDirection: TextDirection.rtl,
        decoration: const InputDecoration(labelText: 'اسم العرض')),
      const SizedBox(height: 12),
      TextField(controller: _bio, textDirection: TextDirection.rtl,
        minLines: 2, maxLines: 4, maxLength: 160,
        decoration: const InputDecoration(labelText: 'نبذة عنك')),
      if (_error != null) Padding(padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(_error!, style: const TextStyle(color: Colors.red))),
      FilledButton.icon(onPressed: _saving ? null : _save,
        icon: const Icon(Icons.save_outlined),
        label: Text(_saving ? 'جارٍ الحفظ...' : 'حفظ الملف الشخصي')),
    ]);
  }
}
