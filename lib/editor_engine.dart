import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'tools_data.dart';

class DesignLayer {
  String id;
  String type;
  String content;
  Offset position;
  double scale;
  double rotation;
  double opacity;
  Color color;
  String font;
  double fontSize;
  String effect;

  DesignLayer({
    required this.id,
    required this.type,
    required this.content,
    this.position = const Offset(100, 100),
    this.scale = 1.0,
    this.rotation = 0.0,
    this.opacity = 1.0,
    this.color = Colors.white,
    this.font = 'Cairo',
    this.fontSize = 28,
    this.effect = 'عادي',
  });
}

class EditorEnginePage extends StatefulWidget {
  final double canvasWidth;
  final double canvasHeight;
  const EditorEnginePage({super.key, this.canvasWidth = 600, this.canvasHeight = 850});

  @override
  State<EditorEnginePage> createState() => _EditorEnginePageState();
}

class _EditorEnginePageState extends State<EditorEnginePage> {
  final GlobalKey _canvasKey = GlobalKey();
  final List<DesignLayer> _layers = [];
  int? _selectedIndex;
  Color _bgColor = const Color(0xFF1A1F27);
  int _counter = 0;

  void _addLayer(String type, String content) {
    setState(() {
      _layers.add(DesignLayer(
        id: 'l${_counter++}',
        type: type,
        content: content,
        position: Offset(50 + (_layers.length * 15) % 150, 50 + (_layers.length * 20) % 200),
      ));
      _selectedIndex = _layers.length - 1;
    });
  }

  void _removeSelected() {
    if (_selectedIndex == null) return;
    setState(() {
      _layers.removeAt(_selectedIndex!);
      _selectedIndex = null;
    });
  }

  Future<void> _exportPng() async {
    final boundary = _canvasKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3.0);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/design_${DateTime.now().millisecondsSinceEpoch}.png');
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم التصدير: ${file.path}')));
  }

  Widget _buildLayerContent(DesignLayer layer) {
    final style = ToolsData.fontStyle(layer.font, layer.fontSize, layer.color, FontWeight.bold);
    if (layer.type == 'text') {
      Widget textWidget = Text(layer.content, style: style);
      if (layer.effect == 'Shadow') {
        return Text(layer.content, style: style.copyWith(shadows: const [Shadow(color: Colors.black, offset: Offset(3, 3), blurRadius: 4)]));
      } else if (layer.effect == 'Stroke') {
        return Stack(children: [
          Text(layer.content, style: style.copyWith(foreground: Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = Colors.black)),
          textWidget,
        ]);
      } else if (layer.effect == 'Background') {
        return Container(color: Colors.black54, padding: const EdgeInsets.all(4), child: textWidget);
      } else if (layer.effect == 'Gradient') {
        return ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(colors: [Colors.cyan, Colors.purple]).createShader(bounds),
          child: Text(layer.content, style: style.copyWith(color: Colors.white)),
        );
      } else if (layer.effect == '3D') {
        return Stack(children: [
          Transform.translate(offset: const Offset(3, 3), child: Text(layer.content, style: style.copyWith(color: Colors.black))),
          textWidget,
        ]);
      }
      return textWidget;
    } else if (layer.type == 'emoji') {
      return Text(layer.content, style: TextStyle(fontSize: layer.fontSize * 1.5));
    } else if (layer.type == 'shape') {
      switch (layer.content) {
        case 'دائرة': return Icon(Icons.circle, size: layer.fontSize * 2, color: layer.color);
        case 'مربع': return Icon(Icons.square, size: layer.fontSize * 2, color: layer.color);
        case 'مثلث': return Icon(Icons.change_history, size: layer.fontSize * 2, color: layer.color);
        case 'نجمة': return Icon(Icons.star, size: layer.fontSize * 2, color: layer.color);
        case 'قلب': return Icon(Icons.favorite, size: layer.fontSize * 2, color: layer.color);
        case 'سهم': return Icon(Icons.arrow_forward, size: layer.fontSize * 2, color: layer.color);
        case 'شمس': return Icon(Icons.wb_sunny, size: layer.fontSize * 2, color: layer.color);
        default: return const SizedBox();
      }
    }
    return const SizedBox();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('محرر التصميم الموحد'),
        actions: [
          IconButton(icon: const Icon(Icons.delete), onPressed: _removeSelected),
          IconButton(icon: const Icon(Icons.download), onPressed: _exportPng),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: InteractiveViewer(
              minScale: 0.4,
              maxScale: 3.0,
              child: Center(
                child: RepaintBoundary(
                  key: _canvasKey,
                  child: Container(
                    width: widget.canvasWidth,
                    height: widget.canvasHeight,
                    color: _bgColor,
                    child: Stack(
                      children: List.generate(_layers.length, (i) {
                        final layer = _layers[i];
                        final isSelected = _selectedIndex == i;
                        return Positioned(
                          left: layer.position.dx,
                          top: layer.position.dy,
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedIndex = i),
                            onPanUpdate: (d) => setState(() {
                              layer.position = Offset(
                                (layer.position.dx + d.delta.dx).clamp(0, widget.canvasWidth - 50),
                                (layer.position.dy + d.delta.dy).clamp(0, widget.canvasHeight - 50),
                              );
                            }),
                            child: Transform.rotate(
                              angle: layer.rotation,
                              child: Opacity(
                                opacity: layer.opacity,
                                child: Transform.scale(
                                  scale: layer.scale,
                                  child: Container(
                                    decoration: isSelected ? BoxDecoration(border: Border.all(color: Colors.blueAccent, width: 1)) : null,
                                    child: _buildLayerContent(layer),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Container(
            height: 210,
            padding: const EdgeInsets.all(8),
            color: const Color(0xFF151A22),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _toolBtn('إضافة نص', Icons.text_fields, () => _addLayer('text', 'نص جديد')),
                      _toolBtn('إيموجي', Icons.emoji_emotions, () => _addLayer('emoji', ToolsData.emojis[_layers.length % ToolsData.emojis.length])),
                      _toolBtn('شكل', Icons.category, () => _addLayer('shape', ToolsData.shapes[_layers.length % ToolsData.shapes.length])),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_selectedIndex != null) _buildLayerControls(_layers[_selectedIndex!]),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _toolBtn(String label, IconData icon, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ElevatedButton.icon(onPressed: onTap, icon: Icon(icon), label: Text(label)),
    );
  }

  Widget _buildLayerControls(DesignLayer layer) {
    return Column(
      children: [
        Row(
          children: [
            const Text('الخط: '),
            DropdownButton<String>(
              value: layer.font,
              items: ToolsData.fonts.map((f) => DropdownMenuItem(value: f, child: Text(f))).toList(),
              onChanged: (v) => setState(() => layer.font = v!),
            ),
            const SizedBox(width: 12),
            const Text('التأثير: '),
            DropdownButton<String>(
              value: layer.effect,
              items: ToolsData.textEffects.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => setState(() => layer.effect = v!),
            ),
          ],
        ),
        Row(
          children: [
            const Text('الحجم: '),
            Expanded(child: Slider(value: layer.fontSize, min: 12, max: 80, onChanged: (v) => setState(() => layer.fontSize = v))),
          ],
        ),
        Row(
          children: [
            const Text('الشفافية: '),
            Expanded(child: Slider(value: layer.opacity, min: 0.1, max: 1.0, onChanged: (v) => setState(() => layer.opacity = v))),
          ],
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ToolsData.palette.map((c) => GestureDetector(
              onTap: () => setState(() => layer.color = c),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: layer.color == c ? Colors.white : Colors.transparent, width: 2)),
                child: CircleAvatar(radius: 12, backgroundColor: c),
              ),
            )).toList(),
          ),
        ),
      ],
    );
  }
}
