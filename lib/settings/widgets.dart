import 'package:flutter/material.dart';

import 'store.dart';
import 'strings.dart';
import 'theme.dart';

// هوية مركز الإعدادات: أبيض وأسود ورمادي فقط
ThemeData monoTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final ink = dark ? Colors.white : const Color(0xFF111111);
  final paper = dark ? const Color(0xFF111111) : Colors.white;
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF777777),
    brightness: brightness,
    dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
  ).copyWith(
    primary: ink,
    onPrimary: paper,
    error: ink,
    onError: paper,
  );
  // تُمرر الألوان من البداية حتى لا يبقى أي لون مشتق من نظام آخر
  final base = appTheme(brightness, scheme: scheme);
  return base.copyWith(
    splashFactory: InkRipple.splashFactory,
    dividerColor: scheme.outlineVariant,
    cardTheme: CardTheme(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      color: dark ? const Color(0xFF1B1B1D) : const Color(0xFFF7F7F8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF1B1B1D) : const Color(0xFFF2F2F3),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}

// يطبق الهوية واتجاه اللغة على صفحة أو نافذة
class MonoScope extends StatelessWidget {
  const MonoScope({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final english = AppSettings.instance.language == 'en';
    final body = Theme(
      data: monoTheme(Theme.of(context).brightness),
      child: Directionality(
        textDirection: english ? TextDirection.ltr : TextDirection.rtl,
        child: child,
      ),
    );
    if (!english) return body;
    return Localizations.override(
        context: context, locale: const Locale('en'), child: body);
  }
}

// صفحة إعدادات: عنوان وزر رجوع ومحتوى يتحدث مع كل تغيير
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.title, required this.builder});
  final String title;
  final List<Widget> Function(BuildContext context) builder;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: AppSettings.instance,
        builder: (context, _) => MonoScope(
          child: Builder(
            builder: (context) {
              final children = builder(context);
              final gap = switch (AppSettings.instance.density) {
                'compact' => 10.0,
                'wide' => 24.0,
                _ => 16.0,
              };
              return Scaffold(
                appBar: AppBar(title: Text(title.tr)),
                body: SafeArea(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: ListView.builder(
                        padding: EdgeInsets.all(gap),
                        itemCount: children.length,
                        itemBuilder: (_, i) => children[i],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
}

void openPage(BuildContext context, Widget page) =>
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));

void say(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> confirm(
    BuildContext context, String title, String message, String ok) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => MonoScope(
      child: AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('إلغاء'.tr)),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true), child: Text(ok)),
        ],
      ),
    ),
  );
  return result ?? false;
}

// ظهور هادئ للعناصر
class Appear extends StatelessWidget {
  const Appear(this.index, this.child, {super.key});
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: 220 + index * 45),
        curve: Curves.easeOutCubic,
        builder: (_, v, child) => Opacity(
          opacity: v,
          child: Transform.translate(
              offset: Offset(0, (1 - v) * 12), child: child),
        ),
        child: child,
      );
}

class Heading extends StatelessWidget {
  const Heading(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
        child: Text(text,
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.w800)),
      );
}

class Note extends StatelessWidget {
  const Note(this.text, {super.key, this.icon = Icons.info_outline});
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(6, 0, 6, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: Theme.of(context).colorScheme.outline),
            const SizedBox(width: 8),
            Expanded(
                child: Text(text,
                    style: Theme.of(context).textTheme.bodySmall)),
          ],
        ),
      );
}

// مجموعة صفوف داخل بطاقة واحدة
class Box extends StatelessWidget {
  const Box(this.children, {super.key});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
        child: Material(
          type: MaterialType.transparency,
          child: Column(children: children),
        ),
      );
}

class Item extends StatelessWidget {
  const Item(this.icon, this.title,
      {super.key, this.subtitle, this.onTap, this.trailing});
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: subtitle == null ? null : Text(subtitle!),
        trailing: trailing ??
            (onTap == null
                ? null
                : const Icon(Icons.arrow_forward_ios, size: 14)),
        onTap: onTap,
      );
}

class Toggle extends StatelessWidget {
  const Toggle(this.icon, this.title, this.field,
      {super.key, this.subtitle, required this.value});
  final IconData icon;
  final String title;
  final String field;
  final String? subtitle;
  final bool value;

  @override
  Widget build(BuildContext context) => SwitchListTile(
        secondary: Icon(icon),
        title: Text(title),
        subtitle: subtitle == null ? null : Text(subtitle!),
        value: value,
        onChanged: (v) => AppSettings.instance.set(field, v),
      );
}

// اختيار واحد من عدة خيارات
class Choices extends StatelessWidget {
  const Choices(
      {super.key,
      required this.options,
      required this.selected,
      required this.onSelected});
  final Map<String, String> options;
  final String selected;
  final void Function(String) onSelected;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
        child: SizedBox(
          width: double.infinity,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final o in options.entries)
                ChoiceChip(
                  label: Text(o.value),
                  selected: selected == o.key,
                  onSelected: (_) => onSelected(o.key),
                ),
            ],
          ),
        ),
      );
}
