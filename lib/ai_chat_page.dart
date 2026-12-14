import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

const String _chatApi = 'https://ai-bridge-next-f30l.onrender.com/api/chat';

class AiChatPage extends StatefulWidget {
  const AiChatPage({super.key});
  @override
  State<AiChatPage> createState() => _AiChatPageState();
}

class _AiChatPageState extends State<AiChatPage> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final List<Map<String, String>> _messages = [];
  bool _busy = false;

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _busy) return;
    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) {
      _showError('سجّل الدخول إلى أثير أولاً.');
      return;
    }
    setState(() {
      _messages.add({'role': 'user', 'content': text});
      _controller.clear();
      _busy = true;
    });
    _toBottom();
    try {
      final response = await http.post(
        Uri.parse(_chatApi),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${session.accessToken}',
        },
        body: jsonEncode({'messages': _messages.takeLast(20).toList()}),
      ).timeout(const Duration(seconds: 70));
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(data['error']?.toString() ?? 'تعذر الاتصال بالمساعد.');
      }
      final answer = data['answer']?.toString() ?? '';
      if (answer.isEmpty) throw Exception('وصل رد فارغ. حاول مرة أخرى.');
      if (!mounted) return;
      setState(() => _messages.add({'role': 'assistant', 'content': answer}));
    } catch (e) {
      if (mounted) _showError(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        _toBottom();
      }
    }
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF6C5CE7), Color(0xFF8D80F2)]),
          borderRadius: BorderRadius.circular(18)),
        margin: const EdgeInsets.fromLTRB(14, 8, 14, 8),
        child: const Row(children: [
          CircleAvatar(backgroundColor: Colors.white, child: Icon(Icons.auto_awesome, color: Color(0xFF6C5CE7))),
          SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('ChatGPT داخل أثير', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
            Text('اسأل وتعلّم واكتب وتحدث بحرية', style: TextStyle(color: Colors.white70, fontSize: 12)),
          ])),
        ]),
      ),
      Expanded(
        child: _messages.isEmpty
          ? const Center(child: Padding(
              padding: EdgeInsets.all(28),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.forum_outlined, size: 54, color: Color(0xFF8D80F2)),
                SizedBox(height: 12),
                Text('مرحباً بك في مساعد أثير', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                SizedBox(height: 6),
                Text('اكتب سؤالك بالأسفل وسيجيبك ChatGPT.', textAlign: TextAlign.center),
              ])))
          : ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              itemCount: _messages.length + (_busy ? 1 : 0),
              itemBuilder: (context, index) {
                if (_busy && index == _messages.length) {
                  return const Align(alignment: Alignment.centerLeft,
                    child: Padding(padding: EdgeInsets.all(10), child: Text('ChatGPT يكتب الآن…')));
                }
                final item = _messages[index];
                final mine = item['role'] == 'user';
                return Align(
                  alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .82),
                    margin: const EdgeInsets.symmetric(vertical: 5),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    decoration: BoxDecoration(
                      color: mine ? const Color(0xFFEDEAFF) : Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(16)),
                    child: SelectableText(item['content'] ?? '',
                      textDirection: TextDirection.rtl,
                      style: TextStyle(color: mine ? const Color(0xFF30256F) : null, height: 1.5)),
                  ),
                );
              }),
      ),
      SafeArea(top: false, child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
        child: Row(children: [
          Expanded(child: TextField(
            controller: _controller,
            minLines: 1,
            maxLines: 4,
            textDirection: TextDirection.rtl,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _send(),
            decoration: const InputDecoration(
              hintText: 'اكتب رسالتك هنا…',
              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(24))),
            ),
          )),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed: _busy ? null : _send,
            icon: const Icon(Icons.send_rounded),
            tooltip: 'إرسال',
          ),
        ]),
      )),
    ]);
  }
}

extension _TakeLast<T> on Iterable<T> {
  Iterable<T> takeLast(int count) {
    final list = toList();
    return list.skip(list.length > count ? list.length - count : 0);
  }
}
