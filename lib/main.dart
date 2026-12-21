import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

void main() => runApp(const SudanDesignApp());

class SudanDesignApp extends StatelessWidget {
  const SudanDesignApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SUDAN DESIGN STUDIO PRO',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        primaryColor: Colors.blueAccent,
        scaffoldBackgroundColor: const Color(0xFF0E1116),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF151A22),
          elevation: 0,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  final List<Map<String, dynamic>> studios = const [
    {'title': 'استوديو الصحف', 'icon': Icons.menu_book, 'color': Colors.orange},
    {'title': 'استوديو البوسترات', 'icon': Icons.image, 'color': Colors.blue},
    {'title': 'استوديو الكروت', 'icon': Icons.credit_card, 'color': Colors.purple},
    {'title': 'استوديو الصور', 'icon': Icons.photo_filter, 'color': Colors.teal},
    {'title': 'استوديو الشعارات', 'icon': Icons.draw, 'color': Colors.red},
    {'title': 'استوديو السوشيال', 'icon': Icons.phone_android, 'color': Colors.green},
    {'title': 'استوديو الكتب', 'icon': Icons.library_books, 'color': Colors.amber},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'SUDAN DESIGN STUDIO PRO',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.1,
          ),
          itemCount: studios.length,
          itemBuilder: (context, i) {
            final s = studios[i];
            return GestureDetector(
              onTap: () {
                if (i == 1) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const PosterStudioPage()),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('${s['title']} قادم في المرحلة القادمة')),
                  );
                }
              },
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1F27),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: s['color'].withOpacity(0.5)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(s['icon'], size: 42, color: s['color']),
                    const SizedBox(height: 10),
                    Text(
                      s['title'],
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class PosterStudioPage extends StatefulWidget {
  const PosterStudioPage({super.key});

  @override
  State<PosterStudioPage> createState() => _PosterStudioPageState();
}

class _PosterStudioPageState extends State<PosterStudioPage> {
  final GlobalKey _canvasKey = GlobalKey();
  File? _image;
  final TextEditingController _titleCtrl = TextEditingController(text: 'عنوان البوستر');
  final TextEditingController _subCtrl = TextEditingController(text: 'نص فرعي');
  Color _textColor = Colors.white;
  Color _bgColor = Colors.black;
  double _textSize = 32;

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() => _image = File(picked.path));
    }
  }

  Future<void> _export() async {
    try {
      final boundary =
          _canvasKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await boundary.toImage(pixelRatio: 2.0);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      final dir = await getApplicationDocumentsDirectory();
      final file = File(
          '${dir.path}/poster_${DateTime.now().millisecondsSinceEpoch}.png');
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم التصدير: ${file.path}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('فشل التصدير: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('استوديو البوسترات'),
        actions: [
          IconButton(icon: const Icon(Icons.download), onPressed: _export),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: RepaintBoundary(
                key: _canvasKey,
                child: Container(
                  width: 300,
                  height: 400,
                  color: _bgColor,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (_image != null)
                        Image.file(_image!, fit: BoxFit.cover),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _titleCtrl.text,
                            style: TextStyle(
                              color: _textColor,
                              fontSize: _textSize,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _subCtrl.text,
                            style: TextStyle(
                              color: _textColor,
                              fontSize: _textSize * 0.5,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: _pickImage,
                      icon: const Icon(Icons.photo),
                      label: const Text('اختيار صورة'),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      onPressed: () => setState(() {}),
                      icon: const Icon(Icons.refresh),
                      label: const Text('تحديث النص'),
                    ),
                  ],
                ),
                TextField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(labelText: 'العنوان'),
                  onChanged: (_) => setState(() {}),
                ),
                TextField(
                  controller: _subCtrl,
                  decoration: const InputDecoration(labelText: 'النص الفرعي'),
                  onChanged: (_) => setState(() {}),
                ),
                Row(
                  children: [
                    const Text('حجم النص'),
                    Expanded(
                      child: Slider(
                        value: _textSize,
                        min: 12,
                        max: 72,
                        onChanged: (v) => setState(() => _textSize = v),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    const Text('لون النص: '),
                    ...Colors.primaries.take(6).map((c) => GestureDetector(
                          onTap: () => setState(() => _textColor = c),
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: 24,
                            height: 24,
                            color: c,
                          ),
                        )),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
