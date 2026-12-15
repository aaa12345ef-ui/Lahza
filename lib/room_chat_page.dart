import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RoomChatPage extends StatefulWidget {
  final String roomId;
  final String roomName;
  const RoomChatPage({super.key, required this.roomId, required this.roomName});

  @override
  State<RoomChatPage> createState() => _RoomChatPageState();
}

class _RoomChatPageState extends State<RoomChatPage> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _client = Supabase.instance.client;
  List<Map<String, dynamic>> _messages = [];
  RealtimeChannel? _channel;
  bool _loading = true;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _subscribe();
  }

  Future<void> _loadMessages() async {
    try {
      final rows = await _client.from('lumia_messages')
          .select('id, sender_id, body, created_at')
          .eq('room_id', widget.roomId)
          .order('created_at', ascending: true)
          .limit(100);
      if (!mounted) return;
      setState(() {
        _messages = List<Map<String, dynamic>>.from(rows);
        _loading = false;
        _error = null;
      });
      _toBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() { _loading = false; _error = 'تعذر تحميل رسائل الغرفة. اسحب للتحديث.'; });
    }
  }

  void _subscribe() {
    _channel = _client.channel('athir-room-${widget.roomId}')
      .onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'lumia_messages',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'room_id',
          value: widget.roomId,
        ),
        callback: (payload) {
          final row = Map<String, dynamic>.from(payload.newRecord);
          if (!mounted || _messages.any((m) => m['id'] == row['id'])) return;
          setState(() => _messages.add(row));
          _toBottom();
        },
      ).subscribe();
  }

  Future<void> _send() async {
    final body = _input.text.trim();
    final user = _client.auth.currentUser;
    if (body.isEmpty || _sending || user == null) return;
    setState(() => _sending = true);
    _input.clear();
    try {
      final row = await _client.from('lumia_messages').insert({
        'room_id': widget.roomId,
        'sender_id': user.id,
        'body': body,
      }).select('id, sender_id, body, created_at').single();
      if (!mounted) return;
      if (!_messages.any((m) => m['id'] == row['id'])) {
        setState(() => _messages.add(Map<String, dynamic>.from(row)));
      }
      _toBottom();
    } catch (e) {
      if (mounted) {
        _input.text = body;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('لم تُرسل الرسالة. تأكد من عضويتك في الغرفة والاتصال.')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
      }
    });
  }

  @override
  void dispose() {
    if (_channel != null) _client.removeChannel(_channel!);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final myId = _client.auth.currentUser?.id;
    return Scaffold(
      appBar: AppBar(title: Text(widget.roomName)),
      body: Column(children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: const Text('دردشة الغرفة النصية • الرسائل تتحدث مباشرة',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 12)),
        ),
        Expanded(child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
            ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(_error!), TextButton(onPressed: _loadMessages, child: const Text('إعادة المحاولة'))
              ]))
            : _messages.isEmpty
              ? const Center(child: Text('ابدأ المحادثة برسالة ترحيب 👋'))
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.all(12),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final m = _messages[index];
                    final mine = m['sender_id'] == myId;
                    return Align(
                      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .82),
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: mine ? Theme.of(context).colorScheme.primaryContainer : Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(16)),
                        child: Text((m['body'] ?? '').toString()),
                      ),
                    );
                  },
                )),
        SafeArea(top: false, child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
          child: Row(children: [
            Expanded(child: TextField(
              controller: _input, minLines: 1, maxLines: 4,
              textDirection: TextDirection.rtl,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              decoration: const InputDecoration(hintText: 'اكتب رسالة في الغرفة…',
                border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(22))),
                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
            )),
            const SizedBox(width: 8),
            IconButton.filled(onPressed: _sending ? null : _send,
              icon: _sending ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.send_rounded)),
          ]),
        )),
      ]),
    );
  }
}
