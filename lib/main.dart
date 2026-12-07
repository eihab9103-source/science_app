import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://' 'rxzciuhnfkrdidionlqe' '.supabase.co',
    anonKey: 'sb_publishable_f-cqBclgTdj6mF3fydkV8A_6YuZ8GyX',
  );
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: Directionality(textDirection: TextDirection.rtl, child: MainScreen()),
  ));
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final db = Supabase.instance.client;
  final grades = ['الصف الأول الإعدادي', 'الصف الثاني الإعدادي', 'الصف الثالث الإعدادي'];
  final units = ['الوحدة الأولى', 'الوحدة الثانية', 'الوحدة الثالثة'];
  final types = ['تمرين وحدة', 'اختبار أسبوعي', 'اختبار شهري'];

  String grade = 'الصف الثالث الإعدادي', unit = 'الوحدة الأولى', type = 'تمرين وحدة', correct = 'A';
  int tab = 0, qIdx = 0, score = 0;
  List qs = [];
  bool started = false;

  final nameCtrl = TextEditingController(), qCtrl = TextEditingController();
  final opts = List.generate(4, (_) => TextEditingController());

  Widget _drop(String val, List<String> list, ValueChanged<String?> fn) => DropdownButton<String>(
    value: val, isExpanded: true, items: list.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(), onChanged: fn,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('منصة العلوم'), backgroundColor: Colors.teal, foregroundColor: Colors.white),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: tab, onTap: (i) => setState(() { tab = i; started = false; }),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.book), label: 'الكتب'),
          BottomNavigationBarItem(icon: Icon(Icons.quiz), label: 'الاختبارات'),
          BottomNavigationBarItem(icon: Icon(Icons.add_box), label: 'أضف سؤال'),
        ],
      ),
      body: tab == 0 ? _booksTab() : (tab == 1 ? _examTab() : _addTab()),
    );
  }

  Widget _booksTab() => Column(children: [
    Padding(padding: const EdgeInsets.all(8), child: _drop(grade, grades, (v) => setState(() => grade = v!))),
    Expanded(child: FutureBuilder(
      future: db.from('books').select().eq('grade', grade),
      builder: (_, s) {
        if (!s.hasData) return const Center(child: CircularProgressIndicator());
        final list = s.data as List;
        return ListView.builder(itemCount: list.length, itemBuilder: (_, i) => ListTile(
          leading: const Icon(Icons.picture_as_pdf, color: Colors.red), title: Text(list[i]['title']),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(appBar: AppBar(), body: SfPdfViewer.network(list[i]['pdf_url'])))),
        ));
      },
    )),
  ]);

  Widget _examTab() {
    if (!started) {
      return Padding(padding: const EdgeInsets.all(16), child: Column(children: [
        TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'اسم الطالب')),
        _drop(grade, grades, (v) => setState(() => grade = v!)),
        _drop(type, types, (v) => setState(() => type = v!)),
        if (type != 'اختبار شهري') _drop(unit, units, (v) => setState(() => unit = v!)),
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: () async {
            var q = db.from('questions').select().eq('grade', grade);
            if (type != 'اختبار شهري') q = q.eq('unit_name', unit);
            final res = List.from(await q)..shuffle();
            int max = type == 'اختبار شهري' ? 20 : (type == 'اختبار أسبوعي' ? 10 : res.length);
            setState(() { qs = res.take(max).toList(); started = qs.isNotEmpty; qIdx = 0; score = 0; });
          },
          child: const Text('توليد وبدء الاختبار'),
        ),
      ]));
    }
    final q = qs[qIdx];
    return Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('س${qIdx + 1}/${qs.length}: ${q['question_text']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 15),
      ...['option_a', 'option_b', 'option_c', 'option_d'].map((k) => ElevatedButton(
        onPressed: () async {
          if (q[k] == q['correct_option']) score++;
          if (qIdx < qs.length - 1) setState(() => qIdx++);
          else {
            await db.from('scores').insert({'student_name': nameCtrl.text, 'grade': grade, 'lesson_name': '$type - $unit', 'score': score, 'total_questions': qs.length});
            if (mounted) showDialog(context: context, builder: (_) => AlertDialog(title: Text('درجتك: $score / ${qs.length}')));
            setState(() => started = false);
          }
        },
        child: Text(q[k]),
      )),
    ]));
  }

  Widget _addTab() => SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(children: [
    _drop(grade, grades, (v) => setState(() => grade = v!)),
    _drop(unit, units, (v) => setState(() => unit = v!)),
    TextField(controller: qCtrl, decoration: const InputDecoration(labelText: 'اكتب السؤال هنا')),
    ...List.generate(4, (i) => TextField(controller: opts[i], decoration: InputDecoration(labelText: 'الاختيار ${['A', 'B', 'C', 'D'][i]}'))),
    _drop(correct, ['A', 'B', 'C', 'D'], (v) => setState(() => correct = v!)),
    const SizedBox(height: 15),
    ElevatedButton(
      onPressed: () async {
        final ans = opts[['A', 'B', 'C', 'D'].indexOf(correct)].text;
        await db.from('questions').insert({
          'grade': grade, 'unit_name': unit, 'lesson_name': unit, 'question_text': qCtrl.text,
          'option_a': opts[0].text, 'option_b': opts[1].text, 'option_c': opts[2].text, 'option_d': opts[3].text, 'correct_option': ans,
        });
        qCtrl.clear(); for (var c in opts) c.clear();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حفظ السؤال!')));
      },
      child: const Text('حفظ السؤال وتفعيل التصحيح التلقائي'),
    ),
  ]));
}
