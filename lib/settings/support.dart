import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../background_manager.dart';
import '../project_storage.dart';
import 'app_info.dart';
import 'services.dart';
import 'store.dart';
import 'strings.dart';
import 'widgets.dart';

const ticketTypes = <String, (IconData, String)>{
  'complaint': (Icons.report_gmailerrorred_outlined, 'إرسال شكوى'),
  'suggestion': (Icons.lightbulb_outline, 'إرسال اقتراح'),
  'technical': (Icons.build_outlined, 'الإبلاغ عن مشكلة تقنية'),
  'bug': (Icons.bug_report_outlined, 'الإبلاغ عن خطأ في التطبيق'),
  'feature': (Icons.add_circle_outline, 'طلب ميزة جديدة'),
  'rating': (Icons.star_outline, 'تقييم تجربة الاستخدام'),
};

String ticketText(Ticket t) => [
      '${'رقم الطلب'.tr}: ${t.number}',
      '${'نوع الطلب'.tr}: ${ticketTypes[t.type]!.$2.tr}',
      '${'العنوان'.tr}: ${t.title}',
      if (t.rating > 0) '${'التقييم'.tr}: ${t.rating}/5',
      '${'بريد الدعم'.tr}: $supportEmail',
      '',
      t.body,
    ].join('\n');

// رسالة بريد جاهزة إلى الدعم
Uri mailLink(String subject, String body) => Uri(
      scheme: 'mailto',
      path: supportEmail,
      query: 'subject=${Uri.encodeComponent(subject)}'
          '&body=${Uri.encodeComponent(body)}',
    );

// بدون مرفقات يفتح البريد مباشرة، ومع المرفقات قائمة المشاركة
Future<bool> shareTicket(Ticket t) async {
  final files = [
    for (final path in [t.image, t.file])
      if (path.isNotEmpty && await File(path).exists()) XFile(path),
  ];
  if (files.isEmpty) {
    var opened = false;
    try {
      opened = await launchUrl(mailLink(t.number, ticketText(t)),
          mode: LaunchMode.externalApplication);
    } catch (e) {
      // لا يوجد تطبيق بريد: ننتقل إلى المشاركة
      opened = false;
    }
    if (opened) {
      t.shared = true;
      await t.save();
      return true;
    }
  }
  final result = files.isEmpty
      ? await Share.share(ticketText(t), subject: t.number)
      : await Share.shareXFiles(files, text: ticketText(t), subject: t.number);
  if (result.status != ShareResultStatus.success) return false;
  t.shared = true;
  await t.save();
  return true;
}

class ComplaintsPage extends StatefulWidget {
  const ComplaintsPage({super.key});

  @override
  State<ComplaintsPage> createState() => _ComplaintsPageState();
}

class _ComplaintsPageState extends State<ComplaintsPage> {
  List<Ticket> _tickets = [];

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final list = await Ticket.all();
    if (mounted) setState(() => _tickets = list);
  }

  Future<void> _open(Widget page) async {
    await Navigator.push(
        context, MaterialPageRoute<void>(builder: (_) => page));
    await _reload();
  }

  @override
  Widget build(BuildContext context) => SettingsPage(
        title: 'الشكاوى والاقتراحات',
        builder: (context) => [
          Box([
            for (final t in ticketTypes.entries)
              Item(t.value.$1, t.value.$2.tr,
                  onTap: () => _open(TicketForm(type: t.key))),
          ]),
          Note('لا يوجد خادم دعم متصل: يُحفظ الطلب في هاتفك برقم مرجعي ثم ترسله أنت عبر واتساب أو البريد. متابعة الحالة وردود الفريق تحتاج خادم دعم'
              .tr),
          Heading('سجل طلباتي'.tr),
          if (_tickets.isEmpty) Note('لا توجد طلبات بعد'.tr),
          for (final t in _tickets)
            Card(
              child: ListTile(
                leading: Icon(ticketTypes[t.type]!.$1),
                title: Text(t.title),
                subtitle: Text(
                    '${t.number} · ${(t.shared ? 'تمت مشاركته' : 'محفوظ في الهاتف').tr}'),
                onTap: () => _open(TicketPage(t)),
              ),
            ),
        ],
      );
}

class TicketForm extends StatefulWidget {
  const TicketForm({super.key, required this.type});
  final String type;

  @override
  State<TicketForm> createState() => _TicketFormState();
}

class _TicketFormState extends State<TicketForm> {
  late String _type = widget.type;
  final _title = TextEditingController();
  final _body = TextEditingController();
  String _image = '';
  String _file = '';
  int _rating = 0;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final path = await BackgroundManager.fromGallery();
      if (path != null && mounted) setState(() => _image = path);
    } catch (e) {
      if (mounted) say(context, 'تعذر فتح الصورة'.tr);
    }
  }

  Future<void> _pickFile() async {
    try {
      final picked = await FilePicker.platform.pickFiles(withData: true);
      final f = picked?.files.first;
      if (f?.bytes == null) return;
      final path = await ProjectStorage.saveFile('attachments',
          '${DateTime.now().millisecondsSinceEpoch}_${f!.name}', f.bytes!);
      if (mounted) setState(() => _file = path);
    } catch (e) {
      if (mounted) say(context, 'تعذر إرفاق الملف'.tr);
    }
  }

  Future<void> _submit() async {
    if (_title.text.trim().isEmpty || _body.text.trim().isEmpty) {
      say(context, 'اكتب العنوان والشرح أولاً'.tr);
      return;
    }
    setState(() => _busy = true);
    final ticket = Ticket(
      number: Ticket.newNumber(),
      type: _type,
      title: _title.text.trim(),
      body: _body.text.trim(),
      created: DateTime.now(),
      image: _image,
      file: _file,
      rating: _type == 'rating' ? _rating : 0,
    );
    try {
      await ticket.save();
      await AppSettings.instance.log('${'طلب جديد'.tr} ${ticket.number}');
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        say(context, 'تعذر حفظ الطلب'.tr);
      }
      return;
    }
    if (!mounted) return;
    final send = await confirm(
        context,
        'تم حفظ طلبك'.tr,
        '${'رقمك المرجعي'.tr}: ${ticket.number}\n${'لن يصل للدعم إلا إذا أرسلته'.tr}',
        'إرسال الآن'.tr);
    if (send) {
      try {
        await shareTicket(ticket);
      } catch (e) {
        if (mounted) say(context, 'تعذرت المشاركة، والطلب محفوظ'.tr);
      }
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => SettingsPage(
        title: 'طلب جديد',
        builder: (context) => [
          DropdownButtonFormField<String>(
            value: _type,
            isExpanded: true,
            decoration: InputDecoration(labelText: 'نوع الطلب'.tr),
            items: [
              for (final t in ticketTypes.entries)
                DropdownMenuItem(value: t.key, child: Text(t.value.$2.tr)),
            ],
            onChanged: (v) => setState(() => _type = v ?? _type),
          ),
          const SizedBox(height: 12),
          if (_type == 'rating')
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    key: ValueKey('star-$i'),
                    icon: Icon(i <= _rating ? Icons.star : Icons.star_outline),
                    onPressed: () => setState(() => _rating = i),
                  ),
              ],
            ),
          TextField(
            key: const ValueKey('ticket-title'),
            controller: _title,
            decoration: InputDecoration(labelText: 'العنوان'.tr),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('ticket-body'),
            controller: _body,
            minLines: 4,
            maxLines: 8,
            decoration: InputDecoration(labelText: 'الشرح'.tr),
          ),
          const SizedBox(height: 12),
          Box([
            Item(Icons.image_outlined, 'إرفاق صورة أو لقطة شاشة'.tr,
                subtitle: _image.isEmpty ? null : 'تم الإرفاق'.tr,
                onTap: _pickImage),
            Item(Icons.attach_file, 'إرفاق ملف'.tr,
                subtitle: _file.isEmpty
                    ? null
                    : _file.split(Platform.pathSeparator).last,
                onTap: _pickFile),
          ]),
          FilledButton.icon(
            onPressed: _busy ? null : _submit,
            icon: const Icon(Icons.send_outlined),
            label: Text('حفظ وإرسال'.tr),
          ),
        ],
      );
}

class TicketPage extends StatelessWidget {
  const TicketPage(this.ticket, {super.key});
  final Ticket ticket;

  @override
  Widget build(BuildContext context) => SettingsPage(
        title: 'تفاصيل الطلب',
        builder: (context) => [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SelectableText(ticketText(ticket)),
            ),
          ),
          FilledButton.icon(
            onPressed: () async {
              try {
                await shareTicket(ticket);
              } catch (e) {
                if (context.mounted) {
                  say(context, 'تعذرت المشاركة، والطلب محفوظ'.tr);
                }
              }
            },
            icon: const Icon(Icons.send_outlined),
            label: Text('إرسال'.tr),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () async {
              if (await confirm(context, 'حذف الطلب'.tr,
                  'يحذف من سجل هاتفك فقط'.tr, 'حذف'.tr)) {
                await ticket.delete();
                if (context.mounted) Navigator.pop(context);
              }
            },
            icon: const Icon(Icons.delete_outline),
            label: Text('حذف الطلب'.tr),
          ),
        ],
      );
}

// ───── المساعدة ─────

Future<void> openLink(BuildContext context, String url) async {
  var ok = false;
  try {
    ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (e) {
    ok = false;
  }
  if (!ok && context.mounted) {
    await Clipboard.setData(ClipboardData(text: url));
    if (context.mounted) say(context, 'تعذر فتح الرابط، فنُسخ لك'.tr);
  }
}

const faqs = <(String, String)>[
  (
    'أين تُحفظ تصميماتي؟',
    'في هذا الهاتف. تجدها في «مشاريعي»، واعمل نسخة احتياطية من الأدوات المتقدمة قبل حذف التطبيق'
  ),
  (
    'كيف أحدث التطبيق؟',
    'من صفحة معلومات التطبيق اضغط «التحقق من التحديثات» ثم ثبت النسخة الجديدة فوق القديمة'
  ),
  (
    'هل يعمل بدون إنترنت؟',
    'نعم للتصميم والحفظ والتصدير. الإنترنت للتحديثات ولتحميل خط أو صورة من رابط'
  ),
  (
    'كيف أضيف خطاً؟',
    'من المظهر ثم نوع الخط ثم «إضافة خط من الهاتف أو من رابط»'
  ),
];

const guide = <(String, String)>[
  (
    'ابدأ تصميماً',
    'من الرئيسية اختر القسم أو «مشروع جديد»، ثم تصميم فارغ أو قالب جاهز'
  ),
  (
    'استوديو الصحف',
    'اختر «صحف ومجلات»، ثم قالباً أو صحيفة فارغة. أضف النصوص والصور من الأدوات أسفل الشاشة'
  ),
  (
    'تغيير الحجم',
    'حدد العنصر واسحب المقابض: الجانبية للعرض، العلوية والسفلية للطول، والزوايا للاثنين'
  ),
  (
    'التصدير',
    'من زر التصدير في المحرر اختر الصيغة ثم احفظ أو شارك'
  ),
];

const privacyPolicy = <String>[
  'لا ينشئ التطبيق حسابات ولا يجمع بيانات ولا يعرض إعلانات',
  'مشاريعك وصورك وملفك الشخصي محفوظة في هاتفك، وحذف التطبيق يحذفها',
  'يتصل بالإنترنت فقط لما تطلبه: التحقق من التحديثات (GitHub) وتحميل خط أو صورة من رابط تكتبه، ونموذج إزالة الخلفية من خدمات جوجل بلاي',
  'الشكاوى لا تُرسل تلقائياً: ترسلها أنت بالتطبيق الذي تختاره',
];

const terms = <String>[
  'التصميمات التي تنشئها ملكك، وأنت مسؤول عن محتواها وعن حقك في الصور والخطوط التي تضيفها',
  'القوالب الصحفية المرفقة أسماؤها وأخبارها خيالية للتصميم، ولا تقدمها كأخبار حقيقية',
  'لا تستخدم التطبيق لتزوير مستندات أو انتحال صفة جهة أو شخص',
  'التطبيق مقدم كما هو دون ضمان، واحتفظ بنسخة احتياطية من أعمالك المهمة',
];

class TextListPage extends StatelessWidget {
  const TextListPage(this.title, this.lines, {super.key});
  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) => SettingsPage(
        title: title,
        builder: (context) => [
          for (var i = 0; i < lines.length; i++)
            Card(
              child: ListTile(
                leading: Text('${i + 1}'),
                title: Text(lines[i].tr),
              ),
            ),
        ],
      );
}

class TopicsPage extends StatelessWidget {
  const TopicsPage(this.title, this.topics, {super.key});
  final String title;
  final List<(String, String)> topics;

  @override
  Widget build(BuildContext context) => SettingsPage(
        title: title,
        builder: (context) => [
          for (final t in topics)
            Card(
              child: ExpansionTile(
                shape: const Border(),
                title: Text(t.$1.tr),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [Text(t.$2.tr)],
              ),
            ),
        ],
      );
}

class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  @override
  Widget build(BuildContext context) => SettingsPage(
        title: 'المساعدة والدعم',
        builder: (context) => [
          Heading('مركز المساعدة'.tr),
          Box([
            Item(Icons.quiz_outlined, 'الأسئلة الشائعة'.tr,
                onTap: () => openPage(
                    context, const TopicsPage('الأسئلة الشائعة', faqs))),
            Item(Icons.menu_book_outlined, 'دليل الاستخدام'.tr,
                onTap: () => openPage(
                    context, const TopicsPage('دليل الاستخدام', guide))),
          ]),
          Heading('الدعم الفني'.tr),
          Box([
            Item(Icons.bug_report_outlined, 'الإبلاغ عن مشكلة'.tr,
                onTap: () =>
                    openPage(context, const TicketForm(type: 'technical'))),
            Item(Icons.support_agent, 'التواصل مع الدعم'.tr,
                subtitle: supportEmail,
                onTap: () => openLink(context, 'mailto:$supportEmail')),
          ]),
          Heading('القانونية'.tr),
          Box([
            Item(Icons.privacy_tip_outlined, 'سياسة الخصوصية'.tr,
                onTap: () => openPage(context,
                    const TextListPage('سياسة الخصوصية', privacyPolicy))),
            Item(Icons.gavel_outlined, 'شروط الاستخدام'.tr,
                onTap: () => openPage(
                    context, const TextListPage('شروط الاستخدام', terms))),
          ]),
        ],
      );
}
