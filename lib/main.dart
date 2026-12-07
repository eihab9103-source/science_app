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
  final nameCtrl = TextEditingController();
  
  // قائمة الصفوف الدراسية
  final List<String> grades = [
    'الصف الأول الإعدادي',
    'الصف الثاني الإعدادي',
    'الصف الثالث الإعدادي',
  ];
  String selectedGrade = 'الصف الثالث الإعدادي';
  int tab = 0, qIdx = 0, score = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('منصة العلوم'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: tab,
        selectedItemColor: Colors.teal,
        onTap: (i) => setState(() => tab = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.book), label: 'الكتب'),
          BottomNavigationBarItem(icon: Icon(Icons.quiz), label: 'الأسئلة'),
        ],
      ),
      body: Column(
        children: [
          // شريط اختيار الصف الدراسي
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Colors.teal.shade50,
            child: Row(
              children: [
                const Text('الصف الدراسي: ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButton<String>(
                    value: selectedGrade,
                    isExpanded: true,
                    items: grades.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                    onChanged: (val) => setState(() {
                      selectedGrade = val!;
                      qIdx = 0;
                      score = 0;
                    }),
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: tab == 0 ? _buildBooks() : _buildQuiz()),
        ],
      ),
    );
  }

  Widget _buildBooks() {
    return FutureBuilder(
      future: db.from('books').select().eq('grade', selectedGrade),
      builder: (ctx, snap) {
        if (snap.hasError) return Center(child: Text('خطأ: ${snap.error}'));
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final books = snap.data as List;
        if (books.isEmpty) return Center(child: Text('لا توجد كتب مضافة لـ $selectedGrade حالياً'));
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: books.length,
          itemBuilder: (_, i) => Card(
            child: ListTile(
              leading: const Icon(Icons.picture_as_pdf, color: Colors.red, size: 35),
              title: Text(books[i]['title'], style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(books[i]['grade']),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => Navigator.push(context, MaterialPageRoute(
                builder: (_) => Directionality(
                  textDirection: TextDirection.rtl,
                  child: Scaffold(
                    appBar: AppBar(title: Text(books[i]['title']), backgroundColor: Colors.teal, foregroundColor: Colors.white),
                    body: SfPdfViewer.network(books[i]['pdf_url']),
                  ),
                ),
              )),
            ),
          ),
        );
      },
    );
  }

  Widget _buildQuiz() {
    return FutureBuilder(
      future: db.from('questions').select().eq('grade', selectedGrade),
      builder: (ctx, snap) {
        if (snap.hasError) return Center(child: Text('خطأ: ${snap.error}'));
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final qs = snap.data as List;
        if (qs.isEmpty) return Center(child: Text('لا توجد أسئلة مضافة لـ $selectedGrade حالياً'));
        final q = qs[qIdx];
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'اكتب اسم الطالب هنا', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 16),
              Text('س${qIdx + 1} من ${qs.length}: ${q['question_text']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 15),
              ...['option_a', 'option_b', 'option_c', 'option_d'].map((k) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                  onPressed: () async {
                    if (q[k] == q['correct_option']) score += (q['points'] as int? ?? 1);
                    if (qIdx < qs.length - 1) {
                      setState(() => qIdx++);
                    } else {
                      await db.from('scores').insert({
                        'student_name': nameCtrl.text.isEmpty ? 'طالب غير مسجل' : nameCtrl.text,
                        'grade': selectedGrade,
                        'lesson_name': q['lesson_name'],
                        'score': score,
                        'total_questions': qs.length,
                      });
                      if (mounted) {
                        showDialog(context: context, builder: (_) => AlertDialog(title: Text('انتهى الاختبار! درجتك: $score')));
                      }
                      setState(() { qIdx = 0; score = 0; });
                    }
                  },
                  child: Text(q[k], style: const TextStyle(fontSize: 16)),
                ),
              )),
            ],
          ),
        );
      },
    );
  }
}
