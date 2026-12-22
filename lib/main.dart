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
import 'package:google_fonts/google_fonts.dart';
import 'text_effects.dart'; // ملف التأثيرات والأشكال الجديد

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
        textTheme: GoogleFonts.cairoTextTheme(ThemeData.dark().textTheme),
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
                if (i == 0) page = const AdvancedNewspaperPage();
                else if (i == 1) page = const PosterStudioPage();
                else if (i == 2) page = const CardStudioPage();
                else if (i == 3) page = const AdvancedPhotoPage();
                else if (i == 4) page = const VectorLogoPage();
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

// استوديو الصحف المتقدم (مع محرر نص متقدم + أشكال)
class AdvancedNewspaperPage extends StatefulWidget {
  const AdvancedNewspaperPage({super.key});
  @override
  State<AdvancedNewspaperPage> createState() => _AdvancedNewspaperPageState();
}

class _AdvancedNewspaperPageState extends State<AdvancedNewspaperPage> {
  final TextEditingController _headline = TextEditingController(text: 'عنوان الصحيفة الرئيسي');
  final TextEditingController _textCtrl = TextEditingController(text: 'نص المقال هنا... يمكنك التفاف النص حول الصورة وربط مربعات النصوص.');
  int _columns = 2;
  Color _textColor = Colors.white;
  Color _bgColor = const Color(0xFF1A1F27);
  String _fontFamily = 'Cairo';
  String _textEffect = 'عادي';

  final List<String> _fonts = ['Cairo', 'Tajawal', 'Amiri', 'Almarai', 'Reem Kufi'];
  final List<String> _effects = ['عادي', 'Stroke', 'Shadow', 'Background', 'Gradient', '3D'];

  TextStyle _getFontStyle(double size, FontWeight weight) {
    final base = _fontFamily == 'Cairo'
        ? GoogleFonts.cairo(fontSize: size, fontWeight: weight, color: _textColor)
        : _fontFamily == 'Tajawal'
            ? GoogleFonts.tajawal(fontSize: size, fontWeight: weight, color: _textColor)
            : _fontFamily == 'Amiri'
                ? GoogleFonts.amiri(fontSize: size, fontWeight: weight, color: _textColor)
                : _fontFamily == 'Almarai'
                    ? GoogleFonts.almarai(fontSize: size, fontWeight: weight, color: _textColor)
                    : GoogleFonts.reemKufi(fontSize: size, fontWeight: weight, color: _textColor);
    return base;
  }

  Widget _buildStyledText(String text, double size, FontWeight weight) {
    final baseStyle = _getFontStyle(size, weight);
    if (_textEffect == 'Shadow') {
      return Text(text, style: baseStyle.copyWith(shadows: [Shadow(color: Colors.black, offset: Offset(3, 3), blurRadius: 4)]));
    } else if (_textEffect == 'Stroke') {
      return Stack(
        children: [
          Text(text, style: baseStyle.copyWith(foreground: Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = Colors.black)),
          Text(text, style: baseStyle),
        ],
      );
    } else if (_textEffect == 'Background') {
      return Container(color: Colors.black54, padding: EdgeInsets.all(4), child: Text(text, style: baseStyle));
    } else if (_textEffect == 'Gradient') {
      return ShaderMask(
        shaderCallback: (bounds) => LinearGradient(colors: [Colors.cyan, Colors.purple]).createShader(bounds),
        child: Text(text, style: baseStyle.copyWith(color: Colors.white)),
      );
    } else if (_textEffect == '3D') {
      return Stack(
        children: [
          Transform.translate(offset: Offset(3, 3), child: Text(text, style: baseStyle.copyWith(color: Colors.black))),
          Text(text, style: baseStyle),
        ],
      );
    }
    return Text(text, style: baseStyle);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('استوديو الصحف المتقدم')),
      body: Column(
        children: [
          Expanded(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 3.0,
              child: Center(
                child: Container(
                  width: 600,
                  height: 850,
                  color: _bgColor,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildStyledText(_headline.text, 28, FontWeight.bold),
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: List.generate(
                          _columns,
                          (i) => Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: _buildStyledText(_textCtrl.text, 14, FontWeight.normal),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Container(
            height: 260,
            padding: const EdgeInsets.all(10),
            color: const Color(0xFF151A22),
            child: SingleChildScrollView(
              child: Column(
                children: [
                  TextField(controller: _headline, decoration: const InputDecoration(labelText: 'العنوان الرئيسي'), onChanged: (_) => setState(() {})),
                  TextField(controller: _textCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'نص المقال'), onChanged: (_) => setState(() {})),
                  Row(
                    children: [
                      const Text('أعمدة: '),
                      DropdownButton<int>(value: _columns, items: [1, 2, 3].map((c) => DropdownMenuItem(value: c, child: Text('$c'))).toList(), onChanged: (v) => setState(() => _columns = v!)),
                      const SizedBox(width: 12),
                      const Text('الخط: '),
                      DropdownButton<String>(value: _fontFamily, items: _fonts.map((f) => DropdownMenuItem(value: f, child: Text(f))).toList(), onChanged: (v) => setState(() => _fontFamily = v!)),
                    ],
                  ),
                  Row(
                    children: [
                      const Text('التأثير: '),
                      DropdownButton<String>(value: _textEffect, items: _effects.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(), onChanged: (v) => setState(() => _textEffect = v!)),
                    ],
                  ),
                  Row(
                    children: [
                      const Text('لون النص: '),
                      ...Colors.primaries.take(6).map((c) => GestureDetector(onTap: () => setState(() => _textColor = c), child: CircleAvatar(radius: 10, backgroundColor: c))),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ================= استوديو البوسترات (مع الأشكال والإيموجي) =================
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
  String _fontFamily = 'Cairo';
  String _shapeType = 'بدون';

  final List<String> _shapes = ['بدون', 'دائرة', 'مربع', 'مثلث', 'نجمة', 'قلب', 'سهم'];
  final List<String> _emojis = ['😀', '😂', '😍', '😎', '🔥', '⭐', '❤️', '👍'];

  TextStyle _getFontStyle() {
    if (_fontFamily == 'Cairo') return GoogleFonts.cairo(fontSize: _textSize, fontWeight: FontWeight.bold, color: _textColor);
    if (_fontFamily == 'Tajawal') return GoogleFonts.tajawal(fontSize: _textSize, fontWeight: FontWeight.bold, color: _textColor);
    if (_fontFamily == 'Amiri') return GoogleFonts.amiri(fontSize: _textSize, fontWeight: FontWeight.bold, color: _textColor);
    return GoogleFonts.almarai(fontSize: _textSize, fontWeight: FontWeight.bold, color: _textColor);
  }

  Future<void> _pickBg() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null) setState(() => _bgImage = File(picked.path));
  }

  Widget _buildShape() {
    switch (_shapeType) {
      case 'دائرة': return Icon(Icons.circle, size: 100, color: Colors.amber);
      case 'مربع': return Container(width: 100, height: 100, color: Colors.blue);
      case 'مثلث': return Icon(Icons.change_history, size: 100, color: Colors.green);
      case 'نجمة': return Icon(Icons.star, size: 100, color: Colors.yellow);
      case 'قلب': return Icon(Icons.favorite, size: 100, color: Colors.red);
      case 'سهم': return Icon(Icons.arrow_forward, size: 100, color: Colors.white);
      default: return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('استوديو البوسترات')),
      body: Column(
        children: [
          Expanded(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 3.0,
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
                        Positioned(left: 10, top: 10, child: _buildShape()),
                        Positioned(
                          left: _textPos.dx,
                          top: _textPos.dy,
                          child: GestureDetector(
                            onPanUpdate: (d) => setState(() {
                              _textPos = Offset((_textPos.dx + d.delta.dx).clamp(0, _canvasW - 100), (_textPos.dy + d.delta.dy).clamp(0, _canvasH - 50));
                            }),
                            child: Text(_titleCtrl.text, style: _getFontStyle()),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Container(
            height: 250,
            padding: const EdgeInsets.all(10),
            color: const Color(0xFF151A22),
            child: SingleChildScrollView(
              child: Column(
                children: [
                  Row(
                    children: [
                      ElevatedButton.icon(onPressed: _pickBg, icon: const Icon(Icons.photo), label: const Text('خلفية')),
                      const SizedBox(width: 8),
                      DropdownButton<String>(value: _shapeType, items: _shapes.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(), onChanged: (v) => setState(() => _shapeType = v!)),
                    ],
                  ),
                  TextField(controller: _titleCtrl, decoration: const InputDecoration(labelText: 'نص البوستر'), onChanged: (_) => setState(() {})),
                  Row(
                    children: [
                      const Text('إيموجي: '),
                      ..._emojis.map((e) => GestureDetector(onTap: () => setState(() => _titleCtrl.text = '${_titleCtrl.text}$e'), child: Text(e, style: const TextStyle(fontSize: 20)))),
                    ],
                  ),
                  Row(children: [const Text('الحجم'), Expanded(child: Slider(value: _textSize, min: 12, max: 60, onChanged: (v) => setState(() => _textSize = v)))]),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ================= استوديو الكروت + QR =================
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('استوديو الكروت')),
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
                    ChoiceChip(label: const Text('أمامي'), selected: !_isBack, onSelected: (_) => setState(() => _isBack = false)),
                    ChoiceChip(label: const Text('خلفي (QR)'), selected: _isBack, onSelected: (_) => setState(() => _isBack = true)),
                  ],
                ),
                if (!_isBack) ...[
                  TextField(controller: _nameCtrl, onChanged: (_) => setState(() {})),
                  TextField(controller: _titleCtrl, onChanged: (_) => setState(() {})),
                ] else
                  TextField(controller: _qrDataCtrl, onChanged: (_) => setState(() {})),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ================= استوديو الصور المتقدم (تم إصلاح image!) =================
class AdvancedPhotoPage extends StatefulWidget {
  const AdvancedPhotoPage({super.key});
  @override
  State<AdvancedPhotoPage> createState() => _AdvancedPhotoPageState();
}

class _AdvancedPhotoPageState extends State<AdvancedPhotoPage> {
  File? _image;
  double _opacity = 1.0;
  Uint8List? _editedBytes;
  bool _isLoading = false;

  Future<void> _pick() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null) setState(() { _image = File(picked.path); _editedBytes = null; });
  }

  Future<void> _applyFilter(String filter) async {
    if (_image == null) return;
    setState(() => _isLoading = true);
    try {
      final bytes = await _image!.readAsBytes();
      img.Image? image = img.decodeImage(bytes);
      if (image == null) return;
      if (filter == 'gray') image = img.grayscale(image);
      else if (filter == 'bright') image = img.adjustColor(image, brightness: 1.3);
      else if (filter == 'contrast') image = img.adjustColor(image, contrast: 1.5);
      else if (filter == 'warm') image = img.adjustColor(image, saturation: 1.3);
      setState(() => _editedBytes = Uint8List.fromList(img.encodeJpg(image!))); // تم الإصلاح هنا
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('استوديو الصور')),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: _isLoading
                  ? const CircularProgressIndicator()
                  : Opacity(
                      opacity: _opacity,
                      child: _editedBytes != null
                          ? Image.memory(_editedBytes!, width: 250)
                          : _image != null
                              ? Image.file(_image!, width: 250)
                              : const Text('اختر صورة'),
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                ElevatedButton.icon(onPressed: _pick, icon: const Icon(Icons.photo), label: const Text('اختيار صورة')),
                Slider(value: _opacity, min: 0.1, max: 1.0, onChanged: (v) => setState(() => _opacity = v)),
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
      child: ActionChip(label: Text(label), onPressed: () => type == 'orig' ? setState(() => _editedBytes = null) : _applyFilter(type)),
    );
  }
}

// ================= استوديو الشعارات المتقدم =================
class VectorLogoPage extends StatefulWidget {
  const VectorLogoPage({super.key});
  @override
  State<VectorLogoPage> createState() => _VectorLogoPageState();
}

class _VectorLogoPageState extends State<VectorLogoPage> {
  List<Offset> _points = [];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الشعارات (Vector)'), actions: [IconButton(icon: const Icon(Icons.clear), onPressed: () => setState(() => _points.clear()))]),
      body: GestureDetector(
        onPanUpdate: (d) => setState(() => _points.add(d.localPosition)),
        child: CustomPaint(painter: _BezierPainter(_points), size: Size.infinite),
      ),
    );
  }
}

class _BezierPainter extends CustomPainter {
  final List<Offset> points;
  _BezierPainter(this.points);
  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final paint = Paint()..color = Colors.redAccent..style = PaintingStyle.stroke..strokeWidth = 3;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      path.quadraticBezierTo(points[i - 1].dx, points[i - 1].dy, points[i].dx, points[i].dy);
    }
    canvas.drawPath(path, paint);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ================= استوديو السوشيال ميديا =================
class SocialStudioPage extends StatefulWidget {
  const SocialStudioPage({super.key});
  @override
  State<SocialStudioPage> createState() => _SocialStudioPageState();
}

class _SocialStudioPageState extends State<SocialStudioPage> {
  final TextEditingController _captionCtrl = TextEditingController(text: 'منشور جديد');
  Color _bgColor = const Color(0xFF0B3D91);
  Color _textColor = Colors.white;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('استوديو السوشيال ميديا')),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: Container(
                width: 300,
                height: 300,
                color: _bgColor,
                alignment: Alignment.center,
                child: Text(_captionCtrl.text, style: TextStyle(color: _textColor, fontSize: 24, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: TextField(controller: _captionCtrl, decoration: const InputDecoration(labelText: 'نص المنشور'), onChanged: (_) => setState(() {})),
          ),
        ],
      ),
    );
  }
}

// ================= استوديو الكتب والمطبوعات =================
class BooksStudioPage extends StatefulWidget {
  const BooksStudioPage({super.key});
  @override
  State<BooksStudioPage> createState() => _BooksStudioPageState();
}

class _BooksStudioPageState extends State<BooksStudioPage> {
  final TextEditingController _bookTitle = TextEditingController(text: 'اسم الكتاب');
  final TextEditingController _bookAuthor = TextEditingController(text: 'المؤلف');
  Color _coverColor = const Color(0xFF1E3A8A);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('استوديو الكتب')),
      body: Column(
        children: [
          Expanded(
            child: Center(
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
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                TextField(controller: _bookTitle, onChanged: (_) => setState(() {})),
                TextField(controller: _bookAuthor, onChanged: (_) => setState(() {})),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
