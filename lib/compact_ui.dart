import 'package:flutter/material.dart';
import 'settings/store.dart';

// قطع الواجهة المدمجة: أيقونة صغيرة باسمها، ونافذة أوامر على شكل شبكة أيقونات

const _blue = Color(0xFF0F52D9);
Color get _navy => Pal.navy;
Color get _soft => Pal.soft;

// يجعل البلاطات أيقونات بلا صناديق داخل لوحة الاستوديو السفلية
class StudioChrome extends InheritedWidget {
  const StudioChrome({super.key, required super.child});
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StudioChrome>() != null;
  @override
  bool updateShouldNotify(StudioChrome oldWidget) => false;
}

class IconTile extends StatelessWidget {
  const IconTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.color = _blue,
    this.width = 62,
  });

  final Widget icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final Color color;
  final double width;

  @override
  Widget build(BuildContext context) =>
      StudioChrome.of(context) ? _plain() : _boxed();

  // داخل الاستوديو: أيقونة واسمها بلا صندوق
  Widget _plain() {
    final dark = Pal.dark;
    final accent = Color(dark ? 0xFF4D8DFF : 0xFF0F52D9);
    final tint =
        active ? accent : (dark ? Color.lerp(color, Colors.white, 0.45)! : color);
    return InkResponse(
      onTap: onTap,
      radius: 32,
      child: SizedBox(
        height: 54,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            IconTheme(
              data: IconThemeData(
                  size: 24 * AppSettings.instance.iconScale, color: tint),
              child: icon,
            ),
            const SizedBox(height: 2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label,
                    style: TextStyle(
                        fontSize: 11,
                        height: 1.3,
                        fontWeight: FontWeight.w700,
                        color: active
                            ? accent
                            : Color(dark ? 0xFFFFFFFF : 0xFF0B1F5C))),
              ),
            ),
            // الأداة المفتوحة يعلّمها خط أزرق
            Container(
                width: 18,
                height: 2,
                color: active ? accent : Colors.transparent),
          ],
        ),
      ),
    );
  }

  Widget _boxed() => Material(
        color: active ? _blue : _soft,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: SizedBox(
            width: width,
            height: 50,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconTheme(
                  data: IconThemeData(
                      size: 20 * AppSettings.instance.iconScale,
                      color: active ? Colors.white : color),
                  child: icon,
                ),
                const SizedBox(height: 2),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(label,
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: active ? Colors.white : _navy)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

// عنوان نافذة أو قسم مع سهم الرجوع
class BackHeader extends StatelessWidget {
  const BackHeader(this.title, {super.key, required this.onBack});
  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 30,
        child: Row(
          children: [
            IconButton(
              tooltip: 'رجوع للأقسام',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 40, minHeight: 30),
              icon: const Icon(Icons.arrow_back, color: _blue, size: 22),
              onPressed: onBack,
            ),
            Text(title,
                style: TextStyle(
                    color: _navy, fontSize: 13, fontWeight: FontWeight.w800)),
          ],
        ),
      );
}

// الأوامر الفرعية كأيقونات في مربع صغير أسفل الشاشة، والصفحة تبقى ظاهرة
Future<T?> showIconMenu<T>(
        BuildContext context, String title, List<(IconData, String, T)> options) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      barrierColor: Colors.black12,
      backgroundColor: Pal.surface,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints:
              BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.45),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
            children: [
              BackHeader(title, onBack: () => Navigator.pop(ctx)),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final o in options)
                    IconTile(
                      width: 78,
                      icon: Icon(o.$1),
                      label: o.$2,
                      onTap: () => Navigator.pop(ctx, o.$3),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
