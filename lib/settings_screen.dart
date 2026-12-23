import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'background_manager.dart';
import 'font_manager.dart';

const appVersion = '1.0.0';

// بروفايل اختياري محفوظ في الهاتف فقط
class Profile {
  const Profile({this.name = '', this.email = '', this.photo});
  final String name;
  final String email;
  final String? photo;

  bool get isEmpty => name.isEmpty;

  static bool validEmail(String value) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value);

  static Future<Profile> load() async {
    final prefs = await SharedPreferences.getInstance();
    return Profile(
      name: prefs.getString('profile_name') ?? '',
      email: prefs.getString('profile_email') ?? '',
      photo: prefs.getString('profile_photo'),
    );
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('profile_name', name);
    await prefs.setString('profile_email', email);
    if (photo != null) await prefs.setString('profile_photo', photo!);
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in ['profile_name', 'profile_email', 'profile_photo']) {
      await prefs.remove(key);
    }
  }
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.onBanner});
  // تغيير صورة الإعلان في الرئيسية
  final Future<void> Function() onBanner;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Profile _profile = const Profile();

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final profile = await Profile.load();
    if (mounted) setState(() => _profile = profile);
  }

  Future<void> _edit() async {
    await Navigator.push(
        context,
        MaterialPageRoute<void>(
            builder: (_) => ProfileScreen(profile: _profile)));
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final p = _profile;
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(12),
              leading: CircleAvatar(
                radius: 26,
                backgroundImage:
                    p.photo == null ? null : FileImage(File(p.photo!)),
                child: p.photo == null ? const Icon(Icons.person) : null,
              ),
              title: Text(p.isEmpty ? 'إنشاء بروفايل (اختياري)' : p.name),
              subtitle: Text(p.isEmpty ? 'اسمك وبريدك وصورتك' : p.email),
              trailing: const Icon(Icons.chevron_left),
              onTap: _edit,
            ),
          ),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.font_download),
                  title: const Text('الخطوط'),
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                          builder: (_) => const FontsScreen())),
                ),
                ListTile(
                  leading: const Icon(Icons.image),
                  title: const Text('صورة الإعلان في الرئيسية'),
                  onTap: widget.onBanner,
                ),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('معلومات التطبيق'),
                  onTap: () => showAboutDialog(
                    context: context,
                    applicationName: 'استوديو التصميم والنشر',
                    applicationVersion: appVersion,
                    children: const [
                      Text('تطبيق للصحف والبوسترات والكروت والشعارات '
                          'ومنشورات السوشيال ميديا والمطبوعات.'),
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
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.profile});
  final Profile profile;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final _name = TextEditingController(text: widget.profile.name);
  late final _email = TextEditingController(text: widget.profile.email);
  late String? _photo = widget.profile.photo;
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final path = await BackgroundManager.fromGallery();
    if (path != null && mounted) setState(() => _photo = path);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    await Profile(
            name: _name.text.trim(), email: _email.text.trim(), photo: _photo)
        .save();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('البروفايل')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: InkWell(
                onTap: _pick,
                child: CircleAvatar(
                  radius: 46,
                  backgroundImage:
                      _photo == null ? null : FileImage(File(_photo!)),
                  child: _photo == null
                      ? const Icon(Icons.add_a_photo, size: 30)
                      : null,
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'اسم المستخدم'),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'اكتب اسمك' : null,
            ),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textDirection: TextDirection.ltr,
              decoration:
                  const InputDecoration(labelText: 'البريد (اختياري)'),
              validator: (v) {
                final value = (v ?? '').trim();
                return value.isEmpty || Profile.validEmail(value)
                    ? null
                    : 'البريد غير صحيح';
              },
            ),
            const SizedBox(height: 12),
            const Text('بياناتك تُحفظ في هذا الهاتف فقط ولا تُرسل لأي جهة.'),
            const SizedBox(height: 16),
            FilledButton(onPressed: _save, child: const Text('حفظ')),
            if (!widget.profile.isEmpty)
              TextButton(
                onPressed: () async {
                  await Profile.clear();
                  if (context.mounted) Navigator.pop(context);
                },
                child: const Text('حذف البروفايل'),
              ),
          ],
        ),
      ),
    );
  }
}
