import 'package:flutter/material.dart';
import 'settings/store.dart';

const _tile = Color(0xFF1D2540);
const _active = Color(0xFF1E6BFF);
const _accent = Color(0xFF8FB8FF);

class ToolItem {
  const ToolItem(this.icon, this.label, this.onTap, {this.active = false});
  final IconData icon;
  final String label;
  // null يعني أن الأداة تحتاج تحديد عنصر أولاً
  final VoidCallback? onTap;
  final bool active;
}

// مربع أداة موحد الشكل في كل الأقسام
class ToolTile extends StatelessWidget {
  const ToolTile(this.item, {super.key});
  final ToolItem item;

  @override
  Widget build(BuildContext context) {
    final off = item.onTap == null;
    final color = off
        ? Colors.white30
        : item.active
            ? Colors.white
            : _accent;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Material(
        color: item.active ? _active : _tile,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: item.onTap,
          child: SizedBox(
            width: 72,
            height: 62,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(item.icon,
                    size: 22 * AppSettings.instance.iconScale, color: color),
                const SizedBox(height: 3),
                Flexible(
                  child: Text(item.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 10,
                          height: 1.2,
                          color: off ? Colors.white30 : Colors.white)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ToolRow extends StatelessWidget {
  const ToolRow(this.items, {super.key});
  final List<ToolItem> items;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 62,
      child: Center(
        child: ListView(
          shrinkWrap: true,
          scrollDirection: Axis.horizontal,
          children: [for (final item in items) ToolTile(item)],
        ),
      ),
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
      color: const Color(0xFF151A22),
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
                        color: name == _group ? _active : null,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 12, color: Colors.white)),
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
