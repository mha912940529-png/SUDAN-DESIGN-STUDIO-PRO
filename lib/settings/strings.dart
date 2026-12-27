import 'store.dart';

// نظام الترجمة المركزي: النص العربي هو المفتاح
const englishStrings = <String, String>{
  'الافتتاحية':
      'Intro',
  'عرض الافتتاحية عند التشغيل':
      'Show the intro at startup',
  'صوت الافتتاحية':
      'Intro sound',
  'يتبع وضع الصامت في الهاتف':
      'Follows the phone silent mode',
  'بريد الدعم':
      'Support email',
  'استوديو التصميم والنشر':
      'Design & Publishing Studio',
  'مركز إعدادات جديد: المظهر والخلفيات والخطوط واللغة والشكاوى والنسخ الاحتياطي':
      'New settings center: appearance, backgrounds, fonts, language, feedback and backup',
  'التحجيم الحر للعناصر والصور في استوديو الصحف':
      'Free resizing of elements and images in the newspaper studio',
  'قوالب صحف جديدة ومكتبة علامات الاقتباس ومعرض قوالب حديث':
      'New newspaper templates, quote marks library and a modern template gallery',
  'أدوات مدمجة وقص للصور ومكتبة PNG في استوديو الصحف':
      'Compact tools, image cropping and a PNG library in the newspaper studio',
  'إلغاء':
      'Cancel',
  'تطبيق':
      'Apply',
  'ابحث عن لغة':
      'Search for a language',
  'العربية مكتملة في كل التطبيق. الإنجليزية مترجمة لمركز الإعدادات فقط، وبقية الشاشات تظل بالعربية':
      'Arabic covers the whole app. English covers the settings center only; other screens stay in Arabic',
  'لا توجد لغة بهذا الاسم':
      'No language with this name',
  'المنطقة':
      'Region',
  'منطقة الجهاز':
      'Device locale',
  'المنطقة الزمنية':
      'Time zone',
  'الإعدادات':
      'Settings',
  'مكتملة':
      'Complete',
  'جزئية: مركز الإعدادات فقط':
      'Partial: settings center only',
  'لا توجد ترجمة بعد':
      'No translation yet',
  'المظهر والتخصيص':
      'Appearance',
  'الشكاوى والاقتراحات':
      'Complaints and suggestions',
  'معلومات التطبيق':
      'About the app',
  'اللغة والمنطقة':
      'Language and region',
  'الإنترنت معطل من إعدادات البيانات':
      'Internet is turned off in data settings',
  'توجد نسخة أحدث رقم':
      'A newer version is available, build',
  'أنت تستخدم أحدث نسخة':
      'You have the latest version',
  'تعذر التحقق. تأكد من الاتصال بالإنترنت':
      'Could not check. Make sure you are online',
  'رقم الإصدار':
      'Version',
  'رقم البناء':
      'Build number',
  'تاريخ آخر تحديث':
      'Last updated',
  'غير متوفر':
      'Not available',
  'اسم المطور':
      'Developer',
  'لم يحدد بعد':
      'Not set yet',
  'التحقق من التحديثات':
      'Check for updates',
  'تنزيل النسخة الجديدة':
      'Download the new version',
  'ما الجديد':
      'What\'s new',
  'اتفاقية الاستخدام':
      'Usage agreement',
  'سياسة الخصوصية':
      'Privacy policy',
  'حقوق الملكية والتراخيص':
      'Ownership and licenses',
  'تعذر فتح إعدادات النظام':
      'Could not open system settings',
  'الأصوات والاهتزاز':
      'Sound and vibration',
  'صوت اللمس':
      'Touch sound',
  'يعمل إذا كان صوت اللمس مفعلاً في الهاتف':
      'Works when touch sounds are on in the phone',
  'اهتزاز اللمس':
      'Touch vibration',
  'الإشعارات والأذونات':
      'Notifications and permissions',
  'الإشعارات':
      'Notifications',
  'التطبيق لا يرسل إشعارات حالياً. اضغط لفتح إعدادها في الهاتف':
      'The app sends no notifications yet. Tap to open the phone setting',
  'أذونات التطبيق':
      'App permissions',
  'تُدار من إعدادات الهاتف':
      'Managed in phone settings',
  'التشغيل عند فتح الهاتف':
      'Start when the phone boots',
  'غير مطبق: تطبيق التصميم لا يحتاج أن يعمل من تلقاء نفسه':
      'Not used: a design app does not need to start by itself',
  'البيانات والخصوصية':
      'Data and privacy',
  'الملفات والتخزين المؤقت':
      'Files and cache',
  'الخصوصية':
      'Privacy',
  'الأمان':
      'Security',
  'البيانات والاستخدام':
      'Data and usage',
  'مكان بياناتك':
      'Where your data lives',
  'مشاريعك وملفك الشخصي وإعداداتك محفوظة في هذا الهاتف فقط':
      'Projects, profile and settings are stored on this phone only',
  'التتبع والإعلانات':
      'Tracking and ads',
  'لا توجد أدوات تتبع ولا إعلانات ولا حسابات':
      'No tracking, no ads, no accounts',
  'الملف الشخصي':
      'Profile',
  'حذف كل بياناتي':
      'Delete all my data',
  'في صفحة الأدوات المتقدمة':
      'In the advanced tools page',
  'لا توجد حسابات ولا كلمات مرور في التطبيق، وحماية ملفاتك هي قفل الهاتف نفسه':
      'The app has no accounts or passwords; your phone lock protects your files',
  'إعدادات قفل الهاتف':
      'Phone lock settings',
  'السماح باستخدام الإنترنت':
      'Allow internet use',
  'للتحقق من التحديثات وتحميل خط أو صورة من رابط':
      'For update checks and loading a font or image from a link',
  'إزالة الخلفية الذكية قد تحمل نموذجها من خدمات جوجل بلاي أول مرة، ولا يتحكم فيها هذا المفتاح':
      'Smart background removal may download its model from Google Play services the first time; this switch does not control it',
  'استهلاك البيانات في الهاتف':
      'Data usage on the phone',
  'إعدادات التطبيق العامة':
      'General settings',
  'رقم الطلب':
      'Request number',
  'نوع الطلب':
      'Request type',
  'العنوان':
      'Title',
  'التقييم':
      'Rating',
  'لا يوجد خادم دعم متصل: يُحفظ الطلب في هاتفك برقم مرجعي ثم ترسله أنت عبر واتساب أو البريد. متابعة الحالة وردود الفريق تحتاج خادم دعم':
      'No support server is connected: the request is saved on your phone with a reference number and you send it by WhatsApp or email. Status tracking and team replies need a support server',
  'سجل طلباتي':
      'My requests',
  'لا توجد طلبات بعد':
      'No requests yet',
  'تعذر فتح الصورة':
      'Could not open the image',
  'تعذر إرفاق الملف':
      'Could not attach the file',
  'اكتب العنوان والشرح أولاً':
      'Write the title and description first',
  'طلب جديد':
      'New request',
  'تعذر حفظ الطلب':
      'Could not save the request',
  'تم حفظ طلبك':
      'Your request is saved',
  'رقمك المرجعي':
      'Your reference number',
  'لن يصل للدعم إلا إذا أرسلته':
      'Support only receives it if you send it',
  'إرسال الآن':
      'Send now',
  'تعذرت المشاركة، والطلب محفوظ':
      'Sharing failed; the request is saved',
  'الشرح':
      'Description',
  'إرفاق صورة أو لقطة شاشة':
      'Attach a photo or screenshot',
  'تم الإرفاق':
      'Attached',
  'إرفاق ملف':
      'Attach a file',
  'حفظ وإرسال':
      'Save and send',
  'إرسال':
      'Send',
  'حذف الطلب':
      'Delete request',
  'يحذف من سجل هاتفك فقط':
      'Removed from your phone history only',
  'حذف':
      'Delete',
  'تعذر فتح الرابط، فنُسخ لك':
      'Could not open the link, so it was copied',
  'مركز المساعدة':
      'Help center',
  'الأسئلة الشائعة':
      'FAQ',
  'دليل الاستخدام':
      'User guide',
  'الدعم الفني':
      'Technical support',
  'الإبلاغ عن مشكلة':
      'Report a problem',
  'التواصل مع الدعم':
      'Contact support',
  'صفحة المشكلات للمشروع على GitHub':
      'The project\'s issues page on GitHub',
  'القانونية':
      'Legal',
  'شروط الاستخدام':
      'Terms of use',
  'إرسال شكوى':
      'Send a complaint',
  'إرسال اقتراح':
      'Send a suggestion',
  'الإبلاغ عن مشكلة تقنية':
      'Report a technical problem',
  'الإبلاغ عن خطأ في التطبيق':
      'Report an app bug',
  'طلب ميزة جديدة':
      'Request a new feature',
  'تقييم تجربة الاستخدام':
      'Rate your experience',
  'تمت مشاركته':
      'Shared',
  'محفوظ في الهاتف':
      'Saved on phone',
  'تفاصيل الطلب':
      'Request details',
  'أين تُحفظ تصميماتي؟':
      'Where are my designs saved?',
  'في هذا الهاتف. تجدها في «مشاريعي»، واعمل نسخة احتياطية من الأدوات المتقدمة قبل حذف التطبيق':
      'On this phone, under My Projects. Make a backup from Advanced tools before deleting the app',
  'كيف أحدث التطبيق؟':
      'How do I update the app?',
  'من صفحة معلومات التطبيق اضغط «التحقق من التحديثات» ثم ثبت النسخة الجديدة فوق القديمة':
      'In About the app tap Check for updates, then install the new version over the old one',
  'هل يعمل بدون إنترنت؟':
      'Does it work offline?',
  'نعم للتصميم والحفظ والتصدير. الإنترنت للتحديثات ولتحميل خط أو صورة من رابط':
      'Yes for designing, saving and exporting. Internet is for updates and loading from links',
  'كيف أضيف خطاً؟':
      'How do I add a font?',
  'من المظهر ثم نوع الخط ثم «إضافة خط من الهاتف أو من رابط»':
      'Appearance, then Font type, then Add a font from the phone or a link',
  'ابدأ تصميماً':
      'Start a design',
  'من الرئيسية اختر القسم أو «مشروع جديد»، ثم تصميم فارغ أو قالب جاهز':
      'From Home pick a section or New project, then a blank design or a template',
  'استوديو الصحف':
      'Newspaper studio',
  'اختر «صحف ومجلات»، ثم قالباً أو صحيفة فارغة. أضف النصوص والصور من الأدوات أسفل الشاشة':
      'Choose Newspapers, then a template or blank page. Add text and images from the bottom tools',
  'تغيير الحجم':
      'Resizing',
  'حدد العنصر واسحب المقابض: الجانبية للعرض، العلوية والسفلية للطول، والزوايا للاثنين':
      'Select an element and drag the handles: sides for width, top and bottom for height, corners for both',
  'التصدير':
      'Exporting',
  'من زر التصدير في المحرر اختر الصيغة ثم احفظ أو شارك':
      'Use the export button in the editor, choose a format, then save or share',
  'لا ينشئ التطبيق حسابات ولا يجمع بيانات ولا يعرض إعلانات':
      'The app creates no accounts, collects no data and shows no ads',
  'مشاريعك وصورك وملفك الشخصي محفوظة في هاتفك، وحذف التطبيق يحذفها':
      'Your projects, images and profile stay on your phone; deleting the app deletes them',
  'يتصل بالإنترنت فقط لما تطلبه: التحقق من التحديثات (GitHub) وتحميل خط أو صورة من رابط تكتبه، ونموذج إزالة الخلفية من خدمات جوجل بلاي':
      'It goes online only for what you ask: update checks (GitHub), loading a font or image from a link you type, and the background removal model from Google Play services',
  'الشكاوى لا تُرسل تلقائياً: ترسلها أنت بالتطبيق الذي تختاره':
      'Complaints are never sent automatically: you send them with the app you choose',
  'التصميمات التي تنشئها ملكك، وأنت مسؤول عن محتواها وعن حقك في الصور والخطوط التي تضيفها':
      'Your designs are yours; you are responsible for their content and your rights to the images and fonts you add',
  'القوالب الصحفية المرفقة أسماؤها وأخبارها خيالية للتصميم، ولا تقدمها كأخبار حقيقية':
      'The bundled newspaper templates use fictional names and news; do not present them as real',
  'لا تستخدم التطبيق لتزوير مستندات أو انتحال صفة جهة أو شخص':
      'Do not use the app to forge documents or impersonate anyone',
  'التطبيق مقدم كما هو دون ضمان، واحتفظ بنسخة احتياطية من أعمالك المهمة':
      'The app is provided as is, without warranty; keep backups of important work',
  'المساعدة والدعم':
      'Help and support',
  'كل تغيير هنا يُطبق فوراً على التطبيق ويُحفظ تلقائياً':
      'Every change applies to the app immediately and is saved automatically',
  'الوضع':
      'Mode',
  'فاتح':
      'Light',
  'داكن':
      'Dark',
  'حسب الجهاز':
      'System',
  'حسب الوقت':
      'By time',
  'يبدأ الوضع الداكن':
      'Dark mode starts',
  'ينتهي الوضع الداكن':
      'Dark mode ends',
  'الخلفية البيضاء أو السوداء تحدد الوضع تلقائياً حتى تبقى الكتابة واضحة':
      'A white or black background sets the mode so text stays readable',
  'خلفية التطبيق':
      'App background',
  'الافتراضية':
      'Default',
  'بيضاء':
      'White',
  'رمادية':
      'Gray',
  'سوداء':
      'Black',
  'نقاط':
      'Dots',
  'خطوط مائلة':
      'Diagonal lines',
  'مربعات':
      'Grid',
  'أمواج':
      'Waves',
  'صورة من المعرض':
      'Photo from gallery',
  'معاينة الخلفية':
      'Background preview',
  'شفافية الخلفية':
      'Background opacity',
  'الخط والأيقونات':
      'Font and icons',
  'حجم الخط':
      'Font size',
  'نوع الخط':
      'Font type',
  'حجم الأيقونات':
      'Icon size',
  'كثافة الواجهة والمسافات':
      'Density and spacing',
  'مضغوطة':
      'Compact',
  'مريحة':
      'Comfortable',
  'واسعة':
      'Wide',
  'صورة الإعلان في الرئيسية':
      'Home banner image',
  'استعادة المظهر الافتراضي':
      'Restore default appearance',
  'ترجع الألوان والخلفية والخط والأحجام كما كانت':
      'Mode, background, font and sizes return to default',
  'استعادة':
      'Restore',
  'تمت استعادة المظهر الافتراضي':
      'Default appearance restored',
  'إضافة خط من الهاتف أو من رابط':
      'Add a font from the phone or a link',
  'استوديو التصميم Abc 123':
      'استوديو التصميم Abc 123',
  'الملف غير صالح لهذا التطبيق':
      'This file is not valid for this app',
  'تصدير الإعدادات':
      'Export settings',
  'تم حفظ ملف الإعدادات':
      'Settings file saved',
  'استيراد الإعدادات':
      'Import settings',
  'تم استيراد الإعدادات':
      'Settings imported',
  'نسخة احتياطية':
      'Backup',
  'تم حفظ النسخة الاحتياطية':
      'Backup saved',
  'استعادة نسخة احتياطية':
      'Restore a backup',
  'تحل بيانات النسخة محل البيانات المطابقة لها':
      'Backup data replaces matching data',
  'تمت الاستعادة. عدد الملفات':
      'Restored. Files',
  'إعادة ضبط الإعدادات':
      'Reset settings',
  'ترجع كل الإعدادات للوضع الأول ولا تحذف مشاريعك':
      'All settings return to default; projects are kept',
  'إعادة ضبط':
      'Reset',
  'تمت إعادة الضبط':
      'Settings reset',
  'حذف كل البيانات':
      'Delete all data',
  'تحذف المشاريع والصور والملف الشخصي والإعدادات، ولا يمكن التراجع':
      'Deletes projects, images, profile and settings. This cannot be undone',
  'حذف نهائي':
      'Delete forever',
  'تم حذف البيانات':
      'Data deleted',
  'التخزين':
      'Storage',
  'مساحة التخزين والملفات المؤقتة':
      'Storage and temporary files',
  'حجم التطبيق':
      'App size',
  'يظهر في صفحة التطبيق بإعدادات الهاتف':
      'Shown on the app page in phone settings',
  'الإعدادات والنسخ':
      'Settings and backups',
  'تعذر التصدير':
      'Export failed',
  'تعذر الاستيراد':
      'Import failed',
  'إنشاء نسخة احتياطية':
      'Create a backup',
  'المشاريع والصور والإعدادات في ملف واحد':
      'Projects, images and settings in one file',
  'تعذر إنشاء النسخة':
      'Could not create the backup',
  'تعذرت الاستعادة':
      'Restore failed',
  'المتابعة':
      'Monitoring',
  'سجل العمليات':
      'Operations log',
  'تشخيص المشكلات':
      'Diagnostics',
  'إعادة الضبط':
      'Reset',
  'تعذرت إعادة الضبط':
      'Reset failed',
  'تعذر الحذف':
      'Delete failed',
  'مسح الملفات المؤقتة':
      'Clear temporary files',
  'تم المسح. المساحة المحررة':
      'Cleared. Space freed',
  'تعذر المسح':
      'Could not clear',
  'تعذرت قراءة التخزين':
      'Could not read storage',
  'ملفاتي':
      'My files',
  'الملفات المؤقتة':
      'Temporary files',
  'المسح لا يحذف مشاريعك':
      'Clearing does not delete your projects',
  'السجل فارغ':
      'The log is empty',
  'مسح السجل':
      'Clear log',
  'يعمل':
      'Working',
  'متصل':
      'Connected',
  'بدء الفحص':
      'Run check',
  'تم نسخ التقرير':
      'Report copied',
  'نسخ التقرير':
      'Copy report',
  'الأدوات المتقدمة':
      'Advanced tools',
  'الصور المستخدمة':
      'Used images',
  'مصغرات المشاريع':
      'Project thumbnails',
  'الخطوط المضافة':
      'Added fonts',
  'مرفقات الطلبات':
      'Request attachments',
  'حفظ الإعدادات':
      'Saving settings',
  'الكتابة في الملفات':
      'Writing files',
  'الخطوط':
      'Fonts',
  'النسخة':
      'Version',
  'الاتصال بخادم التحديثات':
      'Update server connection',
  'النظام':
      'System',
  'لا يوجد إعداد بهذا الاسم':
      'No setting with this name',
  'إنشاء ملف شخصي (اختياري)':
      'Create a profile (optional)',
  'الاسم والصورة والبريد':
      'Name, photo and email',
  'ابحث في الإعدادات':
      'Search settings',
  'الوضع والخلفية والخط والأيقونات':
      'Mode, background, font and icons',
  'لغة الواجهة واتجاهها':
      'Interface language and direction',
  'الأصوات والأذونات والملفات والخصوصية':
      'Sound, permissions, files and privacy',
  'أبلغ عن مشكلة أو اطلب ميزة':
      'Report a problem or ask for a feature',
  'الأسئلة والدليل وسياسة الخصوصية':
      'FAQ, guide and privacy policy',
  'النسخ الاحتياطي والتخزين والتشخيص':
      'Backup, storage and diagnostics',
  'الإصدار والتحديثات وما الجديد':
      'Version, updates and what\'s new',
  'الوضع الداكن والفاتح':
      'Dark and light mode',
  'اللغة':
      'Language',
  'تم حفظ الملف الشخصي':
      'Profile saved',
  'حذف الملف الشخصي':
      'Delete profile',
  'يحذف الاسم والبريد والصورة. مشاريعك تبقى':
      'Removes name, email and photo. Projects stay',
  'تغيير الصورة':
      'Change photo',
  'إزالة الصورة':
      'Remove photo',
  'اسم المستخدم':
      'User name',
  'اكتب اسمك':
      'Enter your name',
  'البريد (اختياري)':
      'Email (optional)',
  'البريد غير صحيح':
      'Invalid email',
  'حفظ':
      'Save',
  'بياناتك تُحفظ في هذا الهاتف فقط ولا تُرسل لأي جهة':
      'Your data stays on this phone and is never sent',
  'إدارة الحساب':
      'Account',
  'لا يستخدم التطبيق حسابات. كلمة المرور وتسجيل الخروج والتحقق من البريد تحتاج خادماً للحسابات غير متوفر حالياً':
      'The app has no accounts. Password, sign-out and email verification need an account server, which is not available',
};

String translate(String text, String language) =>
    language == 'en' ? englishStrings[text] ?? text : text;

extension Translate on String {
  String get tr => translate(this, AppSettings.instance.language);
}

class AppLanguage {
  const AppLanguage(this.code, this.native, this.arabic, this.english,
      this.status,
      {this.supported = false, this.rtl = false});
  final String code, native, arabic, english, status;
  final bool supported, rtl;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    return q.isEmpty ||
        native.toLowerCase().contains(q) ||
        arabic.contains(q) ||
        english.toLowerCase().contains(q);
  }
}

const _none = 'لا توجد ترجمة بعد';

// لا تُعرض لغة كمدعومة إلا إذا كان لها ملف ترجمة فعلي
const languages = <AppLanguage>[
  AppLanguage('ar', 'العربية', 'العربية', 'Arabic', 'مكتملة',
      supported: true, rtl: true),
  AppLanguage('en', 'English', 'الإنجليزية', 'English',
      'جزئية: مركز الإعدادات فقط',
      supported: true),
  AppLanguage('fr', 'Français', 'الفرنسية', 'French', _none),
  AppLanguage('es', 'Español', 'الإسبانية', 'Spanish', _none),
  AppLanguage('de', 'Deutsch', 'الألمانية', 'German', _none),
  AppLanguage('tr', 'Türkçe', 'التركية', 'Turkish', _none),
  AppLanguage('pt', 'Português', 'البرتغالية', 'Portuguese', _none),
  AppLanguage('ru', 'Русский', 'الروسية', 'Russian', _none),
  AppLanguage('zh', '中文', 'الصينية', 'Chinese', _none),
  AppLanguage('ja', '日本語', 'اليابانية', 'Japanese', _none),
  AppLanguage('hi', 'हिन्दी', 'الهندية', 'Hindi', _none),
];
