import 'package:flutter/material.dart';

void main() {
  runApp(const DesignApp());
}

// 1. تشغيل التطبيق
class DesignApp extends StatelessWidget {
  const DesignApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Sudan Design Studio Pro',
      theme: ThemeData.dark(
        useMaterial3: true,
        colorSchemeSeed: Colors.cyan,
      ),
      home: const EditorPage(),
    );
  }
}

// 2. نموذج عنصر النص
class TextItem {
  TextItem(
    this.text,
    this.position, {
    this.size = 28,
    this.color = Colors.black,
  });

  String text;
  Offset position;
  double size;
  Color color;
}

// 3. شاشة المحرر
class EditorPage extends StatefulWidget {
  const EditorPage({super.key});

  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  final List<TextItem> items = [];

  int? selected;

  Size pageSize = const Size(595, 842);

  final TransformationController transform =
      TransformationController();

  // 4. إضافة النصوص
  Future<void> addText() async {
    final controller = TextEditingController(
      text: 'عنوان جديد',
    );

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('إضافة نص'),
          content: TextField(
            controller: controller,
            autofocus: true,
            textDirection: TextDirection.rtl,
            maxLines: 3,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx, controller.text);
              },
              child: const Text('إضافة'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (result != null && result.trim().isNotEmpty) {
      setState(() {
        items.add(
          TextItem(
            result,
            const Offset(60, 80),
          ),
        );

        selected = items.length - 1;
      });
    }
  }

  // 5. حذف العنصر
  void deleteSelected() {
    if (selected == null) return;

    setState(() {
      items.removeAt(selected!);
      selected = null;
    });
  }

  // 6. واجهة التطبيق
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SUDAN DESIGN STUDIO'),
        actions: [
          IconButton(
            tooltip: 'حذف العنصر',
            onPressed:
                selected == null ? null : deleteSelected,
            icon: const Icon(Icons.delete_outline),
          ),

          // 7. مقاسات التصميم
          PopupMenuButton<Size>(
            tooltip: 'حجم الصفحة',
            onSelected: (size) {
              setState(() {
                pageSize = size;
              });
            },
            itemBuilder: (_) {
              return [
                const PopupMenuItem(
                  value: Size(595, 842),
                  child: Text('A4 عمودي'),
                ),
                const PopupMenuItem(
                  value: Size(842, 595),
                  child: Text('A4 أفقي'),
                ),
                const PopupMenuItem(
                  value: Size(1080, 1080),
                  child: Text('بوستر مربع'),
                ),
              ];
            },
          ),
        ],
      ),

      // 8. مساحة التصميم
      body: Container(
        color: const Color(0xff252932),
        child: InteractiveViewer(
          transformationController: transform,
          constrained: false,
          minScale: 0.2,
          maxScale: 5,
          boundaryMargin: const EdgeInsets.all(1000),
          child: Padding(
            padding: const EdgeInsets.all(80),
            child: Container(
              width: pageSize.width,
              height: pageSize.height,
              decoration: const BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black54,
                    blurRadius: 20,
                  ),
                ],
              ),

              // 9. عناصر التصميم
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (var i = 0; i < items.length; i++)
                    Positioned(
                      left: items[i].position.dx,
                      top: items[i].position.dy,
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            selected = i;
                          });
                        },
                        onPanUpdate: (details) {
                          setState(() {
                            items[i].position +=
                                details.delta /
                                transform.value
                                    .getMaxScaleOnAxis();
                          });
                        },
                        child: Container(
                          constraints: BoxConstraints(
                            maxWidth: pageSize.width - 30,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: selected == i
                                  ? Colors.blue
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          child: Text(
                            items[i].text,
                            textDirection:
                                TextDirection.rtl,
                            style: TextStyle(
                              fontSize: items[i].size,
                              color: items[i].color,
                              fontWeight: FontWeight.bold,
                            ),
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

      // 10. شريط الأدوات
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              FilledButton.icon(
                onPressed: addText,
                icon: const Icon(Icons.text_fields),
                label: const Text('إضافة نص'),
              ),
              const SizedBox(width: 12),
              const Text('حجم الخط'),
              Expanded(
                child: Slider(
                  min: 12,
                  max: 100,
                  value: selected == null
                      ? 28
                      : items[selected!].size,
                  onChanged: selected == null
                      ? null
                      : (value) {
                          setState(() {
                            items[selected!].size =
                                value;
                          });
                        },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    transform.dispose();
    super.dispose();
  }
}
