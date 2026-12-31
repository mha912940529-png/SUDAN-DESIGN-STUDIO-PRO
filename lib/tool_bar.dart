import 'package:flutter/material.dart';
import 'settings/store.dart';

Color get _fg => Color(Pal.dark ? 0xFFFFFFFF : 0xFF0B1F5C);
Color get _accent => Color(Pal.dark ? 0xFF8FB8FF : 0xFF0F52D9);

class ToolItem {
  const ToolItem(this.icon, this.label, this.onTap, {this.active = false});
  final IconData icon;
  final String label;
  // null يعني أن الأداة تحتاج تحديد عنصر أولاً
  final VoidCallback? onTap;
  final bool active;
}

// أيقونة باسمها بلا صندوق، بشكل موحد في كل الأقسام
class ToolTile extends StatelessWidget {
  const ToolTile(this.item, {super.key});
  final ToolItem item;

  @override
  Widget build(BuildContext context) {
    final off = item.onTap == null;
    final color = off ? _fg.withOpacity(0.3) : _accent;
    return InkResponse(
      onTap: item.onTap,
      radius: 34,
      child: SizedBox(
        height: 56,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(item.icon,
                size: 24 * AppSettings.instance.iconScale, color: color),
            const SizedBox(height: 2),
            Text(item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 11,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                    color: off
                        ? _fg.withOpacity(0.3)
                        : item.active
                            ? _accent
                            : _fg)),
          ],
        ),
      ),
    );
  }
}

// صفّان من الأيقونات، خمس في عرض الشاشة وما زاد يُسحب أفقياً
class ToolRow extends StatelessWidget {
  const ToolRow(this.items, {super.key});
  final List<ToolItem> items;

  @override
  Widget build(BuildContext context) {
    final per = items.length <= 5 ? 5 : (items.length / 2).ceil().clamp(5, 99);
    return SizedBox(
      height: 112,
      child: LayoutBuilder(builder: (context, constraints) {
        final cell = constraints.maxWidth / 5;
        Widget row(Iterable<ToolItem> members) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final item in members)
                  SizedBox(width: cell, child: ToolTile(item)),
              ],
            );
        return Center(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                row(items.take(per)),
                if (items.length > per) row(items.skip(per)),
              ],
            ),
          ),
        );
      }),
    );
  }
}
// أدوات مقسمة إلى أقسام: أزرار الأقسام فوق وأدوات القسم تحتها
class GroupedToolBar extends StatefulWidget {
  const GroupedToolBar(this.groups, {super.key});
  final Map<String, List<ToolItem>> groups;

  @override
  State<GroupedToolBar> createState() => _GroupedToolBarState();
}

class _GroupedToolBarState extends State<GroupedToolBar> {
  late String _group = widget.groups.keys.first;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Pal.surface,
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              for (final name in widget.groups.keys)
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _group = name),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      decoration: BoxDecoration(
                        border: Border(
                            bottom: BorderSide(
                                width: 2,
                                color: name == _group
                                    ? _accent
                                    : Colors.transparent)),
                      ),
                      child: Text(name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: name == _group
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: name == _group ? _accent : _fg)),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          ToolRow(widget.groups[_group]!),
        ],
      ),
    );
  }
}
