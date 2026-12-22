import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:flutter_svg/flutter_svg.dart';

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
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF151A22), elevation: 0),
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
      appBar: AppBar(title: const Text('SUDAN DESIGN STUDIO PRO', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), centerTitle: true),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 1.1),
          itemCount: studios.length,
          itemBuilder: (context, i) {
            final s = studios[i];
            return GestureDetector(
              onTap: () {
                Widget page;
                if (i == 0) page = const NewspaperStudioPage();
                else if (i == 1) page = const PosterStudioPage();
                else if (i == 2) page = const CardStudioPage();
                else if (i == 3) page = const PhotoEditorPage();
                else if (i == 4) page = const LogoStudioPage();
                else if (i == 5) page = const SocialStudioPage();
                else page = const BooksStudioPage();
                Navigator.push(context, MaterialPageRoute(builder: (_) => page));
              },
              child: Container(
                decoration: BoxDecoration(color: const Color(0xFF1A1F27), borderRadius: BorderRadius.circular(16), border: Border.all(color: s['color'].withOpacity(0.5))),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(s['icon'], size: 42, color: s['color']),
                    const SizedBox(height: 10),
                    Text(s['title'], textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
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

// ================= 1. استوديو الصحف (تخطيط صفحة + تصدير PDF) =================
class NewspaperStudioPage extends StatefulWidget {
  const NewspaperStudioPage({super.key});
  @override
  State<NewspaperStudioPage> createState() => _NewspaperStudioPageState();
}

class _NewspaperStudioPageState extends State<NewspaperStudioPage> {
  final TextEditingController _headline = TextEditingController(text: 'عنوان الصحيفة الرئيسي');
  final TextEditingController _article = TextEditingController(text: 'اكتب هنا نص المقال الصحفي... يمكنك توزيعه على الأعمدة وتنسيق العناوين.');
  int _columns = 2;

  Future<void> _exportPdf() async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(_headline.text, style: pw.TextStyle(fontSize: 26, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 12),
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: List.generate(
                _columns,
                (index) => pw.Expanded(
                  child: pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 6),
                    child: pw.Text(_article.text, style: const pw.TextStyle(fontSize: 12)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    await Printing.layoutPdf(onLayout: (format) async => doc.save());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('استوديو الصحف'), actions: [IconButton(icon: const Icon(Icons.picture_as_pdf), onPressed: _exportPdf)]),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            TextField(controller: _headline, decoration: const InputDecoration(labelText: 'العنوان الرئيسي'), onChanged: (_) => setState(() {})),
            TextField(controller: _article, maxLines: 3, decoration: const InputDecoration(labelText: 'نص المقال'), onChanged: (_) => setState(() {})),
            Row(
              children: [
                const Text('عدد الأعمدة: '),
                DropdownButton<int>(
                  value: _columns,
                  items: [1, 2, 3].map((c) => DropdownMenuItem(value: c, child: Text('$c'))).toList(),
                  onChanged: (v) => setState(() => _columns = v!),
                ),
              ],
            ),
            const Divider(),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_headline.text, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: List.generate(
                        _columns,
                        (i) => Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Text(_article.text, style: const TextStyle(fontSize: 12)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ================= 2. استوديو البوسترات =================
class PosterStudioPage extends StatefulWidget {
  const PosterStudioPage({super.key});
  @override
  State<PosterStudioPage> createState() => _PosterStudioPageState();
}

class _PosterStudioPageState extends State<PosterStudioPage> {
  final GlobalKey _canvasKey = GlobalKey();
  File? _bgImage;
  final TextEditingController _titleCtrl = TextEditingController(text: 'عنوان البوستر');
  Color _textColor = Colors.white;
  Color _bgColor = Colors.black;
  double _canvasW = 320;
  double _canvasH = 420;
  double _textSize = 28;
  Offset _textPos = const Offset(20, 50);

  final List<Map<String, dynamic>> _presets = [
    {'name': 'بوستر', 'w': 320.0, 'h': 420.0},
    {'name': 'إنستغرام', 'w': 320.0, 'h': 320.0},
    {'name': 'فيسبوك', 'w': 320.0, 'h': 180.0},
    {'name': 'ستوري', 'w': 220.0, 'h': 390.0},
    {'name': 'كارت', 'w': 320.0, 'h': 200.0},
  ];

  Future<void> _pickBg() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null) setState(() => _bgImage = File(picked.path));
  }

  Future<void> _export() async {
    final boundary = _canvasKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3.0);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/poster_${DateTime.now().millisecondsSinceEpoch}.png');
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم التصدير: ${file.path}')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('استوديو البوسترات'), actions: [IconButton(icon: const Icon(Icons.download), onPressed: _export)]),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: RepaintBoundary(
                key: _canvasKey,
                child: Container(
                  width: _canvasW,
                  height: _canvasH,
                  color: _bgColor,
                  child: Stack(
                    children: [
                      if (_bgImage != null) Positioned.fill(child: Image.file(_bgImage!, fit: BoxFit.cover)),
                      Positioned(
                        left: _textPos.dx,
                        top: _textPos.dy,
                        child: GestureDetector(
                          onPanUpdate: (d) => setState(() {
                            _textPos = Offset((_textPos.dx + d.delta.dx).clamp(0, _canvasW - 100), (_textPos.dy + d.delta.dy).clamp(0, _canvasH - 50));
                          }),
                          child: Text(_titleCtrl.text, style: TextStyle(color: _textColor, fontSize: _textSize, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(10),
            color: const Color(0xFF151A22),
            child: Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _presets.map((p) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(label: Text(p['name']), onPressed: () => setState(() { _canvasW = p['w']; _canvasH = p['h']; })),
                    )).toList(),
                  ),
                ),
                Row(
                  children: [
                    ElevatedButton.icon(onPressed: _pickBg, icon: const Icon(Icons.photo), label: const Text('خلفية')),
                    const SizedBox(width: 8),
                    ElevatedButton(onPressed: () => setState(() => _bgColor = Colors.primaries[DateTime.now().millisecond % Colors.primaries.length]), child: const Text('لون')),
                  ],
                ),
                TextField(controller: _titleCtrl, decoration: const InputDecoration(labelText: 'نص البوستر'), onChanged: (_) => setState(() {})),
                Row(
                  children: [
                    const Text('الحجم'),
                    Expanded(child: Slider(value: _textSize, min: 12, max: 60, onChanged: (v) => setState(() => _textSize = v))),
                    GestureDetector(onTap: () => setState(() => _textColor = Colors.primaries[DateTime.now().millisecond % Colors.primaries.length]), child: CircleAvatar(radius: 14, backgroundColor: _textColor)),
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

// ================= 3. استوديو الكروت + QR =================
class CardStudioPage extends StatefulWidget {
  const CardStudioPage({super.key});
  @override
  State<CardStudioPage> createState() => _CardStudioPageState();
}

class _CardStudioPageState extends State<CardStudioPage> {
  final GlobalKey _canvasKey = GlobalKey();
  final TextEditingController _nameCtrl = TextEditingController(text: 'اسمك هنا');
  final TextEditingController _titleCtrl = TextEditingController(text: 'مصمم جرافيك');
  final TextEditingController _qrDataCtrl = TextEditingController(text: 'https://github.com');
  Color _cardColor = const Color(0xFF1F2937);
  Color _textColor = Colors.white;
  bool _isBack = false;

  Future<void> _exportCard() async {
    final boundary = _canvasKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3.0);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/card_${DateTime.now().millisecondsSinceEpoch}.png');
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم حفظ الكارت: ${file.path}')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('استوديو الكروت'), actions: [IconButton(icon: const Icon(Icons.download), onPressed: _exportCard)]),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: RepaintBoundary(
                key: _canvasKey,
                child: Container(
                  width: 320,
                  height: 190,
                  decoration: BoxDecoration(color: _cardColor, borderRadius: BorderRadius.circular(16)),
                  padding: const EdgeInsets.all(16),
                  child: _isBack
                      ? Center(child: QrImageView(data: _qrDataCtrl.text, size: 130, backgroundColor: Colors.white))
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(_nameCtrl.text, style: TextStyle(color: _textColor, fontSize: 22, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 6),
                            Text(_titleCtrl.text, style: TextStyle(color: _textColor.withOpacity(0.8), fontSize: 14)),
                          ],
                        ),
                ),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(10),
            color: const Color(0xFF151A22),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ChoiceChip(label: const Text('الوجه الأمامي'), selected: !_isBack, onSelected: (_) => setState(() => _isBack = false)),
                    ChoiceChip(label: const Text('الوجه الخلفي (QR)'), selected: _isBack, onSelected: (_) => setState(() => _isBack = true)),
                  ],
                ),
                if (!_isBack) ...[
                  TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'الاسم'), onChanged: (_) => setState(() {})),
                  TextField(controller: _titleCtrl, decoration: const InputDecoration(labelText: 'المسمى الوظيفي'), onChanged: (_) => setState(() {})),
                ] else ...[
                  TextField(controller: _qrDataCtrl, decoration: const InputDecoration(labelText: 'رابط أو نص الـ QR'), onChanged: (_) => setState(() {})),
                ],
                Row(
                  children: [
                    ElevatedButton(onPressed: () => setState(() => _cardColor = Colors.primaries[DateTime.now().millisecond % Colors.primaries.length]), child: const Text('لون الكارت')),
                    const SizedBox(width: 8),
                    ElevatedButton(onPressed: () => setState(() => _textColor = Colors.primaries[DateTime.now().millisecond % Colors.primaries.length]), child: const Text('لون النص')),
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

// ================= 4. استوديو الصور =================
class PhotoEditorPage extends StatefulWidget {
  const PhotoEditorPage({super.key});
  @override
  State<PhotoEditorPage> createState() => _PhotoEditorPageState();
}

class _PhotoEditorPageState extends State<PhotoEditorPage> {
  File? _imageFile;
  Uint8List? _editedBytes;
  bool _isLoading = false;

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null) setState(() { _imageFile = File(picked.path); _editedBytes = null; });
  }

  Future<void> _applyFilter(String filter) async {
    if (_imageFile == null) return;
    setState(() => _isLoading = true);
    try {
      final bytes = await _imageFile!.readAsBytes();
      img.Image? image = img.decodeImage(bytes);
      if (image == null) return;
      if (filter == 'gray') image = img.grayscale(image);
      else if (filter == 'bright') image = img.adjustColor(image, brightness: 1.3);
      else if (filter == 'contrast') image = img.adjustColor(image, contrast: 1.5);
      else if (filter == 'warm') image = img.adjustColor(image, saturation: 1.3);
      setState(() => _editedBytes = Uint8List.fromList(img.encodeJpg(image)));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveEdited() async {
    if (_editedBytes == null) return;
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/edited_${DateTime.now().millisecondsSinceEpoch}.jpg');
    await file.writeAsBytes(_editedBytes!);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم الحفظ: ${file.path}')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('استوديو الصور'), actions: [IconButton(icon: const Icon(Icons.save), onPressed: _saveEdited)]),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: _isLoading
                  ? const CircularProgressIndicator()
                  : _editedBytes != null
                      ? Image.memory(_editedBytes!)
                      : _imageFile != null
                          ? Image.file(_imageFile!)
                          : const Text('اختر صورة للبدء'),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(10),
            color: const Color(0xFF151A22),
            child: Column(
              children: [
                ElevatedButton.icon(onPressed: _pickImage, icon: const Icon(Icons.photo), label: const Text('اختيار صورة')),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _filterBtn('أصلي', 'orig'),
                      _filterBtn('أبيض وأسود', 'gray'),
                      _filterBtn('ساطع', 'bright'),
                      _filterBtn('تباين', 'contrast'),
                      _filterBtn('دافئ', 'warm'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterBtn(String label, String type) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        label: Text(label),
        onPressed: () => type == 'orig' ? setState(() => _editedBytes = null) : _applyFilter(type),
      ),
    );
  }
}

// ================= 5. استوديو الشعارات (أشكال + SVG) =================
class LogoStudioPage extends StatefulWidget {
  const LogoStudioPage({super.key});
  @override
  State<LogoStudioPage> createState() => _LogoStudioPageState();
}

class _LogoStudioPageState extends State<LogoStudioPage> {
  final GlobalKey _canvasKey = GlobalKey();
  String _shape = 'circle';
  Color _color = Colors.redAccent;
  final TextEditingController _textCtrl = TextEditingController(text: 'LOGO');

  Future<void> _exportPng() async {
    final boundary = _canvasKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3.0);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/logo_${DateTime.now().millisecondsSinceEpoch}.png');
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم حفظ الشعار PNG: ${file.path}')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('استوديو الشعارات'), actions: [IconButton(icon: const Icon(Icons.download), onPressed: _exportPng)]),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: RepaintBoundary(
                key: _canvasKey,
                child: Container(
                  width: 220,
                  height: 220,
                  color: Colors.black,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (_shape == 'circle') Icon(Icons.circle, size: 140, color: _color),
                      if (_shape == 'square') Container(width: 120, height: 120, color: _color),
                      if (_shape == 'triangle') Icon(Icons.change_history, size: 160, color: _color),
                      Text(_textCtrl.text, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ChoiceChip(label: const Text('دائرة'), selected: _shape == 'circle', onSelected: (_) => setState(() => _shape = 'circle')),
                    ChoiceChip(label: const Text('مربع'), selected: _shape == 'square', onSelected: (_) => setState(() => _shape = 'square')),
                    ChoiceChip(label: const Text('مثلث'), selected: _shape == 'triangle', onSelected: (_) => setState(() => _shape = 'triangle')),
                  ],
                ),
                TextField(controller: _textCtrl, decoration: const InputDecoration(labelText: 'نص الشعار'), onChanged: (_) => setState(() {})),
                ElevatedButton(onPressed: () => setState(() => _color = Colors.primaries[DateTime.now().millisecond % Colors.primaries.length]), child: const Text('تغيير اللون')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ================= 6. استوديو السوشيال ميديا =================
class SocialStudioPage extends StatefulWidget {
  const SocialStudioPage({super.key});
  @override
  State<SocialStudioPage> createState() => _SocialStudioPageState();
}

class _SocialStudioPageState extends State<SocialStudioPage> {
  final GlobalKey _canvasKey = GlobalKey();
  File? _bgImage;
  final TextEditingController _captionCtrl = TextEditingController(text: 'منشور جديد');
  Color _bgColor = const Color(0xFF0B3D91);
  Color _textColor = Colors.white;
  double _canvasW = 320;
  double _canvasH = 320;

  final List<Map<String, dynamic>> _socialPresets = [
    {'name': 'فيسبوك منشور', 'w': 320.0, 'h': 320.0},
    {'name': 'غلاف فيسبوك', 'w': 320.0, 'h': 120.0},
    {'name': 'إنستغرام مربع', 'w': 320.0, 'h': 320.0},
    {'name': 'إنستغرام ستوري', 'w': 200.0, 'h': 356.0},
    {'name': 'يوتيوب ثامنيل', 'w': 320.0, 'h': 180.0},
  ];

  Future<void> _pickBg() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null) setState(() => _bgImage = File(picked.path));
  }

  Future<void> _export() async {
    final boundary = _canvasKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3.0);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/social_${DateTime.now().millisecondsSinceEpoch}.png');
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم التصدير: ${file.path}')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('استوديو السوشيال ميديا'), actions: [IconButton(icon: const Icon(Icons.download), onPressed: _export)]),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: RepaintBoundary(
                key: _canvasKey,
                child: Container(
                  width: _canvasW,
                  height: _canvasH,
                  color: _bgColor,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (_bgImage != null) Image.file(_bgImage!, fit: BoxFit.cover),
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(_captionCtrl.text, style: TextStyle(color: _textColor, fontSize: 24, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(10),
            color: const Color(0xFF151A22),
            child: Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _socialPresets.map((p) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(label: Text(p['name']), onPressed: () => setState(() { _canvasW = p['w']; _canvasH = p['h']; })),
                    )).toList(),
                  ),
                ),
                Row(
                  children: [
                    ElevatedButton.icon(onPressed: _pickBg, icon: const Icon(Icons.photo), label: const Text('خلفية')),
                    const SizedBox(width: 8),
                    ElevatedButton(onPressed: () => setState(() => _bgColor = Colors.primaries[DateTime.now().millisecond % Colors.primaries.length]), child: const Text('لون')),
                  ],
                ),
                TextField(controller: _captionCtrl, decoration: const InputDecoration(labelText: 'نص المنشور'), onChanged: (_) => setState(() {})),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ================= 7. استوديو الكتب والمطبوعات (غلاف + PDF متعدد الصفحات) =================
class BooksStudioPage extends StatefulWidget {
  const BooksStudioPage({super.key});
  @override
  State<BooksStudioPage> createState() => _BooksStudioPageState();
}

class _BooksStudioPageState extends State<BooksStudioPage> {
  final GlobalKey _canvasKey = GlobalKey();
  final TextEditingController _bookTitle = TextEditingController(text: 'اسم الكتاب');
  final TextEditingController _bookAuthor = TextEditingController(text: 'المؤلف');
  final TextEditingController _pagesCtrl = TextEditingController(text: 'محتوى الصفحة الأولى...\n\nمحتوى الصفحة الثانية...');
  Color _coverColor = const Color(0xFF1E3A8A);

  Future<void> _exportBookPdf() async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a5,
        build: (ctx) => pw.Container(
          color: PdfColor.fromInt(_coverColor.value),
          padding: const pw.EdgeInsets.all(24),
          child: pw.Center(
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Text(_bookTitle.text, style: pw.TextStyle(fontSize: 28, fontWeight: pw.FontWeight.bold, color: PdfColors.white)),
                pw.SizedBox(height: 16),
                pw.Text(_bookAuthor.text, style: const pw.TextStyle(fontSize: 18, color: PdfColors.white)),
              ],
            ),
          ),
        ),
      ),
    );
    final pages = _pagesCtrl.text.split('\n\n');
    for (final p in pages) {
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a5,
          build: (ctx) => pw.Padding(
            padding: const pw.EdgeInsets.all(24),
            child: pw.Text(p, style: const pw.TextStyle(fontSize: 14)),
          ),
        ),
      );
    }
    await Printing.layoutPdf(onLayout: (format) async => doc.save());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('استوديو الكتب'), actions: [IconButton(icon: const Icon(Icons.picture_as_pdf), onPressed: _exportBookPdf)]),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: RepaintBoundary(
                  key: _canvasKey,
                  child: Container(
                    width: 220,
                    height: 300,
                    color: _coverColor,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(_bookTitle.text, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        Text(_bookAuthor.text, style: const TextStyle(color: Colors.white70, fontSize: 16), textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            TextField(controller: _bookTitle, decoration: const InputDecoration(labelText: 'عنوان الكتاب'), onChanged: (_) => setState(() {})),
            TextField(controller: _bookAuthor, decoration: const InputDecoration(labelText: 'المؤلف'), onChanged: (_) => setState(() {})),
            TextField(controller: _pagesCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'صفحات الكتاب (افصل بين الصفحات بسطر فارغ)')),
            Row(
              children: [
                ElevatedButton(onPressed: () => setState(() => _coverColor = Colors.primaries[DateTime.now().millisecond % Colors.primaries.length]), child: const Text('لون الغلاف')),
                const SizedBox(width: 8),
                ElevatedButton(onPressed: _exportBookPdf, child: const Text('تصدير PDF')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
