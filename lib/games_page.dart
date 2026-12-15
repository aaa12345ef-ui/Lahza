import 'package:flutter/material.dart';

class AthirGamesPage extends StatefulWidget {
  const AthirGamesPage({super.key});
  @override
  State<AthirGamesPage> createState() => _AthirGamesPageState();
}

class _AthirGamesPageState extends State<AthirGamesPage> {
  static const _questions = <Map<String, Object>>[
    {'q':'كم عدد أيام الأسبوع؟','a':['5','7','10'],'correct':1},
    {'q':'ما الكوكب المعروف بالكوكب الأحمر؟','a':['المريخ','الزهرة','زحل'],'correct':0},
    {'q':'كم ضلعًا للمثلث؟','a':['2','3','4'],'correct':1},
    {'q':'ما عاصمة المملكة العربية السعودية؟','a':['جدة','الرياض','أبها'],'correct':1},
    {'q':'أي حيوان يُعرف بسفينة الصحراء؟','a':['الحصان','الجمل','الغزال'],'correct':1},
  ];
  int _index = 0, _score = 0;
  bool _finished = false, _answered = false;
  int? _selected;
  void _answer(int choice) {
    if (_answered || _finished) return;
    setState(() {
      _answered = true;
      _selected = choice;
      if (choice == _questions[_index]['correct']) _score++;
    });
  }
  void _next() {
    setState(() {
      if (_index == _questions.length - 1) { _finished = true; }
      else { _index++; _answered = false; _selected = null; }
    });
  }
  void _restart() => setState(() { _index = 0; _score = 0; _finished = false; _answered = false; _selected = null; });

  @override
  Widget build(BuildContext context) {
    if (_finished) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.emoji_events_outlined, size: 64),
      const SizedBox(height: 12),
      Text('نتيجتك: $_score من ${_questions.length}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
      const SizedBox(height: 16), FilledButton(onPressed: _restart, child: const Text('العب مرة أخرى')),
    ]));
    final q = _questions[_index];
    final answers = q['a'] as List<String>;
    return ListView(padding: const EdgeInsets.all(20), children: [
      const Text('تحدي المعلومات', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      Text('سؤال ${_index + 1} من ${_questions.length}  •  النقاط: $_score'),
      const SizedBox(height: 20),
      LinearProgressIndicator(value: (_index + 1) / _questions.length),
      const SizedBox(height: 24),
      Card(child: Padding(padding: const EdgeInsets.all(22),
        child: Text(q['q'] as String, style: const TextStyle(fontSize: 21), textAlign: TextAlign.center))),
      const SizedBox(height: 12),
      for (var i = 0; i < answers.length; i++)
        Padding(padding: const EdgeInsets.only(bottom: 10), child: OutlinedButton(
          onPressed: _answered ? null : () => _answer(i),
          child: Padding(padding: const EdgeInsets.all(10), child: Text(answers[i] + (_answered && i == _questions[_index]['correct'] ? ' ✓' : (_answered && i == _selected ? ' ✕' : '')))))),
      if (_answered) ...[
        Text(_selected == _questions[_index]['correct'] ? 'إجابة صحيحة!' : 'الإجابة الصحيحة: ${answers[_questions[_index]['correct'] as int]}',
          textAlign: TextAlign.center),
        const SizedBox(height: 12),
        FilledButton(onPressed: _next, child: Text(_index == _questions.length - 1 ? 'عرض النتيجة' : 'السؤال التالي')),
      ],
      const SizedBox(height: 12),
      const Text('لعبة معلومات ترفيهية مجانية؛ لا رهانات ولا مشتريات.', textAlign: TextAlign.center),
    ]);
  }
}
