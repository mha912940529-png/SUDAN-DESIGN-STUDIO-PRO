import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'background_manager.dart';
import 'settings/strings.dart';
import 'settings/widgets.dart';

// ملف شخصي اختياري محفوظ في الهاتف فقط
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
    if (photo != null) {
      await prefs.setString('profile_photo', photo!);
    } else {
      await prefs.remove('profile_photo');
    }
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in ['profile_name', 'profile_email', 'profile_photo']) {
      await prefs.remove(key);
    }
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
    try {
      final path = await BackgroundManager.fromGallery();
      if (path != null && mounted) setState(() => _photo = path);
    } catch (e) {
      if (mounted) say(context, 'تعذر فتح الصورة'.tr);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    await Profile(
            name: _name.text.trim(), email: _email.text.trim(), photo: _photo)
        .save();
    if (!mounted) return;
    say(context, 'تم حفظ الملف الشخصي'.tr);
    Navigator.maybePop(context);
  }

  Future<void> _delete() async {
    if (!await confirm(context, 'حذف الملف الشخصي'.tr,
        'يحذف الاسم والبريد والصورة. مشاريعك تبقى'.tr, 'حذف'.tr)) {
      return;
    }
    await Profile.clear();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => MonoScope(
        child: Builder(
          builder: (context) => Scaffold(
            appBar: AppBar(title: Text('الملف الشخصي'.tr)),
            body: Form(
              key: _form,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: InkWell(
                        onTap: _pick,
                        customBorder: const CircleBorder(),
                        child: CircleAvatar(
                          radius: 46,
                          backgroundImage: _photo == null
                              ? null
                              : FileImage(File(_photo!)),
                          child: _photo == null
                              ? const Icon(Icons.add_a_photo_outlined, size: 30)
                              : null,
                        ),
                      ),
                    ),
                    TextButton(
                        onPressed: _pick, child: Text('تغيير الصورة'.tr)),
                    if (_photo != null)
                      TextButton(
                        onPressed: () => setState(() => _photo = null),
                        child: Text('إزالة الصورة'.tr),
                      ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _name,
                      decoration:
                          InputDecoration(labelText: 'اسم المستخدم'.tr),
                      validator: (v) =>
                          (v ?? '').trim().isEmpty ? 'اكتب اسمك'.tr : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textDirection: TextDirection.ltr,
                      decoration:
                          InputDecoration(labelText: 'البريد (اختياري)'.tr),
                      validator: (v) {
                        final value = (v ?? '').trim();
                        return value.isEmpty || Profile.validEmail(value)
                            ? null
                            : 'البريد غير صحيح'.tr;
                      },
                    ),
                    const SizedBox(height: 16),
                    FilledButton(onPressed: _save, child: Text('حفظ'.tr)),
                    const SizedBox(height: 12),
                    Note('بياناتك تُحفظ في هذا الهاتف فقط ولا تُرسل لأي جهة'.tr),
                    Heading('إدارة الحساب'.tr),
                    Note(
                        'لا يستخدم التطبيق حسابات. كلمة المرور وتسجيل الخروج والتحقق من البريد تحتاج خادماً للحسابات غير متوفر حالياً'
                            .tr,
                        icon: Icons.cloud_off_outlined),
                    if (!widget.profile.isEmpty)
                      OutlinedButton.icon(
                        onPressed: _delete,
                        icon: const Icon(Icons.delete_outline),
                        label: Text('حذف الملف الشخصي'.tr),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
