import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AthirFeedPage extends StatefulWidget {
  const AthirFeedPage({super.key});

  @override
  State<AthirFeedPage> createState() => _AthirFeedPageState();
}

class _AthirFeedPageState extends State<AthirFeedPage> {
  final _client = Supabase.instance.client;
  final _composer = TextEditingController();
  late Future<List<Map<String, dynamic>>> _posts;
  bool _publishing = false;

  @override
  void initState() {
    super.initState();
    _posts = _loadPosts();
  }

  Future<List<Map<String, dynamic>>> _loadPosts() async {
    final rows = await _client
        .from('athir_posts')
        .select('id,user_id,body,image_url,created_at')
        .order('created_at', ascending: false)
        .limit(50);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> _refresh() async {
    final next = _loadPosts();
    setState(() => _posts = next);
    await next;
  }

  Future<void> _publish() async {
    final body = _composer.text.trim();
    final user = _client.auth.currentUser;
    if (body.isEmpty || _publishing || user == null) return;
    if (body.length > 500) {
      _notice('المنشور طويل. الحد الأقصى 500 حرف.');
      return;
    }
    setState(() => _publishing = true);
    try {
      await _client.from('athir_posts').insert({
        'user_id': user.id,
        'body': body,
      });
      _composer.clear();
      await _refresh();
      if (mounted) _notice('نُشر تحديثك بنجاح.');
    } on PostgrestException catch (e) {
      if (mounted) _notice('تعذر النشر: ${e.message}');
    } catch (_) {
      if (mounted) _notice('تعذر النشر. تحقق من الاتصال ثم حاول مجدداً.');
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  void _notice(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  String _dateLabel(dynamic value) {
    final date = DateTime.tryParse((value ?? '').toString())?.toLocal();
    if (date == null) return '';
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d/$m/${date.year}  ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _composer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final myId = _client.auth.currentUser?.id;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('شارك لحظتك مع مجتمع أثير',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _composer,
                    minLines: 2,
                    maxLines: 5,
                    maxLength: 500,
                    textDirection: TextDirection.rtl,
                    decoration: const InputDecoration(
                      hintText: 'بماذا تفكر؟',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: FilledButton.icon(
                      onPressed: _publishing ? null : _publish,
                      icon: _publishing
                          ? const SizedBox(width: 16, height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.send_rounded),
                      label: Text(_publishing ? 'جارٍ النشر...' : 'نشر'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _posts,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return ListView(children: [
                    const SizedBox(height: 70),
                    const Icon(Icons.cloud_off, size: 42),
                    const Center(child: Text('تعذر تحميل المنشورات.')),
                    Center(child: TextButton(
                      onPressed: _refresh,
                      child: const Text('إعادة المحاولة'),
                    )),
                  ]);
                }
                final rows = snapshot.data ?? [];
                if (rows.isEmpty) {
                  return ListView(children: const [
                    SizedBox(height: 70),
                    Icon(Icons.forum_outlined, size: 48),
                    Center(child: Text('لا توجد منشورات بعد. ابدأ أول مشاركة!')),
                  ]);
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                  itemCount: rows.length,
                  itemBuilder: (context, index) {
                    final post = rows[index];
                    final owner = post['user_id']?.toString() == myId;
                    final body = (post['body'] ?? '').toString();
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                const CircleAvatar(
                                  child: Icon(Icons.person_outline),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(owner ? 'أنت' : 'عضو في أثير',
                                          style: const TextStyle(fontWeight: FontWeight.bold)),
                                      Text(_dateLabel(post['created_at']),
                                          style: Theme.of(context).textTheme.bodySmall),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            SelectableText(body,
                                textDirection: TextDirection.rtl,
                                style: const TextStyle(fontSize: 15, height: 1.5)),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
