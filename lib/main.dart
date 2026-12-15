import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'ai_chat_page.dart';
import 'room_chat_page.dart';
import 'profile_page.dart';
import 'games_page.dart';
import 'feed_page.dart';

const url = String.fromEnvironment('SUPABASE_URL');
const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
const bg = Color(0xFFF8F9FA), panel = Color(0xFFFFFFFF), purple = Color(0xFF6C5CE7), gold = Color(0xFFFDCB6E), ink = Color(0xFF2D3436), muted = Color(0xFF636E72);
final ValueNotifier<ThemeMode> athirThemeMode = ValueNotifier(ThemeMode.light);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (url.isNotEmpty && key.isNotEmpty) await Supabase.initialize(url: url, publishableKey: key);
  runApp(const AthirApp());
}

class AthirApp extends StatelessWidget {
  const AthirApp({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ThemeMode>(
    valueListenable: athirThemeMode,
    builder: (context, mode, _) => MaterialApp(
      debugShowCheckedModeBanner: false, title: 'ATHIR', themeMode: mode,
      theme: ThemeData(brightness: Brightness.light, scaffoldBackgroundColor: bg,
        colorScheme: ColorScheme.fromSeed(seedColor: purple, brightness: Brightness.light, primary: purple, secondary: gold, surface: panel),
        appBarTheme: const AppBarTheme(backgroundColor: bg, foregroundColor: ink, elevation: 0, centerTitle: true),
        cardTheme: CardThemeData(color: panel, elevation: 1, margin: const EdgeInsets.symmetric(vertical: 6), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
        inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: panel, labelStyle: const TextStyle(color: muted), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE8EAED))), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE8EAED))), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: purple, width: 1.5))),
        textTheme: GoogleFonts.cairoTextTheme(ThemeData.light().textTheme).apply(bodyColor: ink, displayColor: ink), useMaterial3: true),
      darkTheme: ThemeData(brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(seedColor: purple, brightness: Brightness.dark, primary: const Color(0xFF9A8FFF), secondary: gold),
        scaffoldBackgroundColor: const Color(0xFF1A1A2E),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF1A1A2E), foregroundColor: Color(0xFFE8EAED), elevation: 0, centerTitle: true),
        cardTheme: CardThemeData(color: const Color(0xFF252540), elevation: 1, margin: const EdgeInsets.symmetric(vertical: 6), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
        textTheme: GoogleFonts.cairoTextTheme(ThemeData.dark().textTheme), useMaterial3: true),
      home: url.isEmpty || key.isEmpty ? const SetupPage() : const AuthGate(),
    ),
  );
}

class Brand extends StatelessWidget {
  const Brand({super.key});
  @override
  Widget build(BuildContext context) => Column(children: [
    Container(width: 74, height: 74, decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(23), gradient: const LinearGradient(colors: [purple, gold])),
      child: const Center(child: Text('أ', style: TextStyle(fontSize: 48, fontWeight: FontWeight.w900)))),
    const SizedBox(height: 8), const Text('A T H I R', style: TextStyle(fontSize: 22, letterSpacing: 5, fontWeight: FontWeight.bold)),
    const Text('عالمك يبدأ هنا', style: TextStyle(color: purple)),
  ]);
}
class SetupPage extends StatelessWidget {
  const SetupPage({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Padding(
    padding: EdgeInsets.all(25), child: Column(mainAxisSize: MainAxisSize.min, children: [
      Brand(), SizedBox(height: 20), Text('أضف إعدادات Supabase عند البناء لتفعيل التطبيق.', textAlign: TextAlign.center)
    ]))));
}
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = Supabase.instance.client.auth;
    return StreamBuilder<AuthState>(
      stream: auth.onAuthStateChange,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snap.data?.event == AuthChangeEvent.passwordRecovery) {
          return const PasswordRecoveryPage();
        }
        final user = snap.data?.session?.user ?? auth.currentUser;
        return user != null ? const HomePage() : const LoginPage();
      },
    );
  }
}
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}
class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController(), password = TextEditingController();
  bool signup = false, busy = false;
  String? error;
  Future<void> submit() async {
    setState(() { busy = true; error = null; });
    try {
      final a = Supabase.instance.client.auth;
      if (signup) {
        await a.signUp(
          email: email.text.trim(),
          password: password.text,
          emailRedirectTo: 'com.athir.social://login-callback/',
        ).timeout(const Duration(seconds: 25));
      } else {
        await a.signInWithPassword(email: email.text.trim(), password: password.text)
            .timeout(const Duration(seconds: 25));
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => error = friendlyAuthError(e.message));
    } on SocketException {
      if (mounted) setState(() => error = 'لا يمكن الوصول إلى خادم ATHIR عبر هذه الشبكة. افحص الإنترنت أو جرّب شبكة أخرى ثم أعد المحاولة.');
    } on TimeoutException {
      if (mounted) setState(() => error = 'انتهت مهلة الاتصال بالخادم. تحقق من الشبكة ثم اضغط دخول مجدداً.');
    } catch (_) {
      if (mounted) setState(() => error = 'تعذر الاتصال بالخادم. تحقق من الإنترنت ثم أعد المحاولة.');
    }
    finally { if (mounted) setState(() => busy = false); }
  }
  Future<void> resetPassword() async {
    final address = email.text.trim();
    if (address.isEmpty) {
      setState(() => error = 'اكتب البريد الإلكتروني أولاً ثم اضغط نسيت كلمة المرور.');
      return;
    }
    setState(() { busy = true; error = null; });
    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(
        address,
        redirectTo: 'com.athir.social://login-callback/',
      ).timeout(const Duration(seconds: 25));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('إذا كان البريد مسجلاً، فستصلك رسالة استعادة. افحص الوارد والرسائل غير المرغوب فيها.')),
        );
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => error = e.message);
    } on TimeoutException {
      if (mounted) setState(() => error = 'انتهت مهلة الطلب. تحقق من الاتصال ثم حاول مجدداً.');
    } catch (_) {
      if (mounted) setState(() => error = 'تعذر إرسال طلب الاستعادة. حاول لاحقاً.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
  String friendlyAuthError(String message) {
    final m = message.toLowerCase();
    if (m.contains('invalid login credentials')) {
      return 'البريد الإلكتروني أو كلمة المرور غير صحيحة. تأكد من بيانات الحساب أو استخدم استعادة كلمة المرور.';
    }
    if (m.contains('email not confirmed')) {
      return 'البريد الإلكتروني غير مؤكّد. افحص رسالة التأكيد.';
    }
    if (m.contains('too many requests')) {
      return 'محاولات كثيرة. انتظر قليلاً ثم حاول مجدداً.';
    }
    return message;
  }
  @override
  void dispose() { email.dispose(); password.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(body: SafeArea(child: Center(child: SingleChildScrollView(
    padding: const EdgeInsets.all(24), child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420),
    child: Column(children: [
      const Brand(), const SizedBox(height: 28), Text(signup ? 'إنشاء حساب' : 'تسجيل الدخول', style: const TextStyle(fontSize: 23)),
      const SizedBox(height: 16),
      TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'البريد الإلكتروني', filled: true, fillColor: panel, border: OutlineInputBorder())),
      const SizedBox(height: 12),
      TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'كلمة المرور', filled: true, fillColor: panel, border: OutlineInputBorder())),
      if (error != null) Padding(padding: const EdgeInsets.all(8), child: Text(error!, style: const TextStyle(color: Colors.redAccent))),
      const SizedBox(height: 14),
      SizedBox(width: double.infinity, child: FilledButton(onPressed: busy ? null : submit, child: Text(busy ? 'انتظر...' : signup ? 'إنشاء الحساب' : 'دخول'))),
      if (!signup)
        TextButton(
          onPressed: busy ? null : resetPassword,
          child: const Text('نسيت كلمة المرور؟ استعادة عبر البريد'),
        ),
      TextButton(onPressed: busy ? null : () => setState(() { signup = !signup; error = null; }),
        child: Text(signup ? 'لديك حساب؟ دخول' : 'إنشاء حساب جديد')),
    ]))))));
}
class PasswordRecoveryPage extends StatefulWidget {
  const PasswordRecoveryPage({super.key});
  @override
  State<PasswordRecoveryPage> createState() => _PasswordRecoveryPageState();
}
class _PasswordRecoveryPageState extends State<PasswordRecoveryPage> {
  final password = TextEditingController();
  bool busy = false;
  String? error;
  Future<void> savePassword() async {
    if (password.text.length < 8) {
      setState(() => error = 'اجعل كلمة المرور 8 أحرف على الأقل.');
      return;
    }
    setState(() { busy = true; error = null; });
    try {
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(password: password.text),
      ).timeout(const Duration(seconds: 25));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تحديث كلمة المرور. يمكنك متابعة استخدام أثير.')),
        );
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => error = e.message);
    } on TimeoutException {
      if (mounted) setState(() => error = 'انتهت مهلة الاتصال. حاول مجدداً.');
    } catch (_) {
      if (mounted) setState(() => error = 'تعذر تحديث كلمة المرور. حاول مجدداً.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
  @override
  void dispose() { password.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Brand(), const SizedBox(height: 24),
          const Text('تعيين كلمة مرور جديدة', style: TextStyle(fontSize: 22)),
          const SizedBox(height: 14),
          TextField(controller: password, obscureText: true,
            decoration: const InputDecoration(labelText: 'كلمة المرور الجديدة')),
          if (error != null) Padding(padding: const EdgeInsets.all(8),
            child: Text(error!, style: const TextStyle(color: Colors.redAccent))),
          const SizedBox(height: 14),
          SizedBox(width: double.infinity, child: FilledButton(
            onPressed: busy ? null : savePassword,
            child: Text(busy ? 'جارٍ الحفظ...' : 'حفظ كلمة المرور'))),
        ]),
      ),
    ))),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}
class _HomePageState extends State<HomePage> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    const pages = [RoomsPage(), AthirFeedPage(), AiChatPage(), AthirGamesPage(), WalletPage(), AthirProfilePage()];
    return Scaffold(appBar: AppBar(title: const Text('أثـيـر  •  ATHIR', style: TextStyle(letterSpacing: 1, fontWeight: FontWeight.bold)),
      actions: [
        IconButton(tooltip: 'تبديل الوضع الليلي', onPressed: () => athirThemeMode.value = athirThemeMode.value == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark,
          icon: Icon(athirThemeMode.value == ThemeMode.dark ? Icons.light_mode : Icons.dark_mode)),
        IconButton(tooltip: 'تسجيل الخروج', onPressed: () => Supabase.instance.client.auth.signOut(), icon: const Icon(Icons.logout))
      ]),
      body: pages[tab], bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (v) => setState(() => tab = v),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.forum_outlined), label: 'الغرف'),
        NavigationDestination(icon: Icon(Icons.dynamic_feed_outlined), label: 'المنشورات'),
        NavigationDestination(icon: Icon(Icons.auto_awesome), label: 'ChatGPT'),
        NavigationDestination(icon: Icon(Icons.sports_esports), label: 'الألعاب'),
        NavigationDestination(icon: Icon(Icons.account_balance_wallet), label: 'المحفظة'),
        NavigationDestination(icon: Icon(Icons.person), label: 'حسابي'),
      ]));
  }
}
class RoomsPage extends StatefulWidget {
  const RoomsPage({super.key});
  @override
  State<RoomsPage> createState() => _RoomsPageState();
}
class _RoomsPageState extends State<RoomsPage> {
  late Future<List<Map<String, dynamic>>> rooms;
  @override
  void initState() { super.initState(); rooms = load(); }
  Future<List<Map<String, dynamic>>> load() async {
    final rows = await Supabase.instance.client.from('lumia_rooms').select('id,name,level')
      .eq('is_public', true).order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }
  Future<void> addRoom() async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (d) => AlertDialog(
      title: const Text('إنشاء غرفة'), content: TextField(controller: c, decoration: const InputDecoration(labelText: 'اسم الغرفة')),
      actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('إنشاء'))]));
    if (ok != true || c.text.trim().isEmpty) return;
    try {
      final client = Supabase.instance.client;
      final room = await client.from('lumia_rooms').insert({
        'owner_id': client.auth.currentUser!.id, 'name': c.text.trim(),
        'description': '', 'is_public': true, 'level': 1, 'progress_coins': 0})
        .select('id,name').single();
      await client.from('lumia_room_members').insert({
        'room_id': room['id'], 'user_id': client.auth.currentUser!.id, 'member_role': 'owner'});
      if (mounted) {
        setState(() => rooms = load());
        Navigator.push(context, MaterialPageRoute(builder: (_) => RoomChatPage(
          roomId: room['id'].toString(), roomName: room['name'].toString())));
      }
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر الإنشاء: ' + e.toString()))); }
  }
  Future<void> enterRoom(Map<String, dynamic> room) async {
    final client = Supabase.instance.client;
    final uid = client.auth.currentUser!.id;
    try {
      final existing = await client.from('lumia_room_members').select('user_id')
        .eq('room_id', room['id']).eq('user_id', uid).maybeSingle();
      if (existing == null) {
        await client.from('lumia_room_members').insert({'room_id': room['id'], 'user_id': uid, 'member_role': 'member'});
      }
      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute(builder: (_) => RoomChatPage(
        roomId: room['id'].toString(), roomName: room['name'].toString())));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر دخول الغرفة. حاول مجدداً.')));
    }
  }
  @override
  Widget build(BuildContext context) => RefreshIndicator(onRefresh: () async => setState(() => rooms = load()),
    child: ListView(padding: const EdgeInsets.all(16), children: [
      Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(colors: [Color(0xFF6C5CE7), Color(0xFF8D80F2)])),
        child: const Text('مرحباً بك في أثير\nاكتشف الغرف وتواصل مع المجتمع بالدردشة النصية', style: TextStyle(fontSize: 20, color: Colors.white, fontWeight: FontWeight.bold))),
      const SizedBox(height: 16), Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        const Text('غرف المجتمع', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        FilledButton.tonalIcon(onPressed: addRoom, icon: const Icon(Icons.add), label: const Text('غرفة'))]),
      FutureBuilder<List<Map<String, dynamic>>>(future: rooms, builder: (_, s) {
        if (s.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (s.hasError) return Notice(text: 'تعذر تحميل الغرف. تحقق من الجداول والصلاحيات.');
        final rows = s.data ?? [];
        if (rows.isEmpty) return const Notice(text: 'لا توجد غرف بعد. أنشئ أول غرفة.');
        return Column(
          children: rows.map((r) {
            return Card(
              color: panel,
              child: ListTile(
                leading: const Icon(Icons.graphic_eq, color: purple),
                title: Text((r['name'] ?? 'غرفة').toString()),
                subtitle: Text('المستوى ${r["level"] ?? 1} • دردشة نصية'),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () => enterRoom(r),
              ),
            );
          }).toList(),
        );
      }),
    ]));
  }
class WalletPage extends StatefulWidget {
  const WalletPage({super.key});
  @override
  State<WalletPage> createState() => _WalletPageState();
}

class _WalletPageState extends State<WalletPage> {
  late Future<Map<String, dynamic>> _data;
  final _client = Supabase.instance.client;
  String get _uid => _client.auth.currentUser!.id;

  @override
  void initState() {
    super.initState();
    _data = _load();
  }

  Future<Map<String, dynamic>> _load() async {
    final results = await Future.wait([
      _client.from('lumia_wallets').select('balance').eq('user_id', _uid).maybeSingle(),
      _client.from('lumia_gifts').select('code,name,coin_cost').eq('is_active', true).order('coin_cost'),
      _client.from('lumia_coin_ledger').select('delta,reason,created_at').eq('user_id', _uid).order('created_at', ascending: false).limit(10),
    ]);
    return {
      'balance': (results[0] as Map<String, dynamic>?)?['balance'] ?? 0,
      'gifts': List<Map<String, dynamic>>.from(results[1] as List),
      'ledger': List<Map<String, dynamic>>.from(results[2] as List),
    };
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _data = next);
    await next;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
    future: _data,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.hasError) {
        return Center(child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_off, size: 42),
            const SizedBox(height: 10),
            const Text('تعذر تحميل المحفظة. تحقق من صلاحيات الجداول والاتصال.', textAlign: TextAlign.center),
            TextButton(onPressed: _refresh, child: const Text('إعادة المحاولة')),
          ]),
        ));
      }
      final data = snapshot.data!;
      final gifts = data['gifts'] as List<Map<String, dynamic>>;
      final ledger = data['ledger'] as List<Map<String, dynamic>>;
      return RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(padding: const EdgeInsets.all(18), children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(colors: [Color(0xFF6C5CE7), Color(0xFF8D80F2)]),
            ),
            child: Column(children: [
              const Icon(Icons.account_balance_wallet, size: 42, color: Colors.white),
              const SizedBox(height: 8),
              const Text('رصيد العملات الترفيهية', style: TextStyle(color: Colors.white, fontSize: 18)),
              Text('${data['balance']}', style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.bold)),
              const Text('عملات افتراضية داخل أثير فقط', style: TextStyle(color: Colors.white70)),
            ]),
          ),
          const SizedBox(height: 22),
          const Text('الهدايا المتاحة', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
          if (gifts.isEmpty)
            const Notice(text: 'لا توجد هدايا مفعّلة حالياً.')
          else
            ...gifts.map((gift) => Card(child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.card_giftcard)),
              title: Text((gift['name'] ?? 'هدية').toString()),
              subtitle: Text('السعر الافتراضي: ${gift['coin_cost']} عملة'),
              trailing: const Icon(Icons.lock_outline),
            ))),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('عرض فقط حالياً؛ إرسال الهدايا وتغيير الأرصدة غير مفعّلين حتى تكتمل حماية العمليات على الخادم.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 12)),
          ),
          const SizedBox(height: 12),
          const Text('آخر حركات الرصيد', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
          if (ledger.isEmpty)
            const Notice(text: 'لا توجد حركات مسجلة.')
          else
            ...ledger.map((entry) {
              final delta = (entry['delta'] as num?)?.toInt() ?? 0;
              return Card(child: ListTile(
                leading: Icon(delta >= 0 ? Icons.add_circle_outline : Icons.remove_circle_outline,
                  color: delta >= 0 ? Colors.green : Colors.orange),
                title: Text((entry['reason'] ?? 'حركة رصيد').toString()),
                trailing: Text('${delta > 0 ? '+' : ''}$delta'),
                subtitle: Text((entry['created_at'] ?? '').toString()),
              ));
            }),
        ]),
      );
    },
  );
}
class GamesPage extends StatelessWidget {
  const GamesPage({super.key});
  @override
  Widget build(BuildContext context) => const Notice(text: 'قسم الألعاب قيد التجهيز. ألعاب ترفيهية بلا مراهنات.');
}
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext context) => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
    const CircleAvatar(radius: 38, backgroundColor: const Color(0xFFEDEAFF), child: Icon(Icons.person, size: 42, color: purple)),
    const SizedBox(height: 12), const Text('حساب أثير', style: TextStyle(fontSize: 20)),
    Text(Supabase.instance.client.auth.currentUser?.email ?? ''), const Text('الملف الشخصي قيد التطوير')
  ]));
}
class Notice extends StatelessWidget {
  final String text;
  const Notice({super.key, required this.text});
  @override
  Widget build(BuildContext context) => Container(width: double.infinity, padding: const EdgeInsets.all(22),
    margin: const EdgeInsets.only(top: 14), decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(18)),
    child: Text(text, textAlign: TextAlign.center));
}
