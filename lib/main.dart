import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
        url: https://rxzciuhnfkrdidionlqe.supabase.co/storage/v1/object/sign/books/Oleum.pdf?token=eyJraWQiOiJlMjU5YTQzNS0xZGY4LTQ1MTYtOGM2Yy1kZTYwOTg3MGU2ZGMiLCJhbGciOiJFUzI1NiJ9.eyJ1cmwiOiJib29rcy9PbGV1bS5wZGYiLCJzY29wZSI6ImRvd25sb2FkIiwiaWF0IjoxNzk2NjI4ODQwLCJleHAiOjE4MjgxNjQ4NDB9.Vk-iB-EoWEU7e_LwR5nriVFp79dRVtG0latHFqHewOnP1GoX0lNNCfc0ZcO5Tl2cfSN2xyfF6OcJ3qz1bjVgdQ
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
  int tab = 0, qIdx = 0, score = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('منصة العلوم'), backgroundColor: Colors.teal, foregroundColor: Colors.white),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: tab,
        onTap: (i) => setState(() => tab = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.book), label: 'الكتب'),
          BottomNavigationBarItem(icon: Icon(Icons.quiz), label: 'الأسئلة'),
        ],
      ),
      body: tab == 0 ? _buildBooks() : _buildQuiz(),
    );
  }

  Widget _buildBooks() {
    return FutureBuilder(
      future: db.from('books').select(),
      builder: (ctx, snap) {
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final books = snap.data as List;
        return ListView.builder(
          itemCount: books.length,
          itemBuilder: (_, i) => ListTile(
            leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
            title: Text(books[i]['title']),
            onTap: () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => Scaffold(appBar: AppBar(), body: SfPdfViewer.network(books[i]['pdf_url'])),
            )),
          ),
        );
      },
    );
  }

  Widget _buildQuiz() {
    return FutureBuilder(
      future: db.from('questions').select(),
      builder: (ctx, snap) {
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final qs = snap.data as List;
        if (qs.isEmpty) return const Center(child: Text('لا توجد أسئلة'));
        final q = qs[qIdx];
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'اسم الطالب')),
              const SizedBox(height: 20),
              Text('س${qIdx + 1}: ${q['question_text']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 15),
              ...['option_a', 'option_b', 'option_c', 'option_d'].map((k) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ElevatedButton(
                  onPressed: () async {
                    if (q[k] == q['correct_option']) score += (q['points'] as int? ?? 1);
                    if (qIdx < qs.length - 1) {
                      setState(() => qIdx++);
                    } else {
                      await db.from('scores').insert({'student_name': nameCtrl.text, 'grade': q['grade'], 'lesson_name': q['lesson_name'], 'score': score, 'total_questions': qs.length});
                      if (mounted) showDialog(context: context, builder: (_) => AlertDialog(title: Text('درجتك: $score')));
                      setState(() { qIdx = 0; score = 0; });
                    }
                  },
                  child: Text(q[k]),
                ),
              )),
            ],
          ),
        );
      },
    );
  }
}

