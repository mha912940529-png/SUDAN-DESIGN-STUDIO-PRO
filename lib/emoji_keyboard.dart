import 'package:flutter/material.dart';

// كل عنصر: الإيموجي ثم كلمات البحث، مفصولة بـ ;
const _data = <String, String>{
  'وجوه': '😀 ابتسامه فرح;😃 سعيد;😄 ضحك;😁 ابتسامه عريضه;😆 ضحك;😅 عرق احراج;'
      '😂 ضحك دموع;🤣 ضحك شديد;😊 خجل لطيف;😇 ملاك براءه;🙂 ابتسامه;😉 غمزه;'
      '😌 راحه;😍 حب عيون قلوب;🥰 حب;😘 قبله;😋 لذيذ;😎 نظاره رائع;🤩 انبهار نجوم;'
      '🥳 احتفال حفله;😏 مكر;😒 ملل;😔 حزين;😟 قلق;🙁 زعل;😣 تعب;😫 ارهاق;'
      '🥺 رجاء;😢 دمعه حزن;😭 بكاء;😤 غضب;😠 زعلان;😡 غاضب;🤯 صدمه;😳 خجل;'
      '🥵 حر;🥶 برد;😱 خوف صراخ;🤗 حضن;🤔 تفكير;🤫 سكوت;🤐 صمت;😴 نوم;'
      '🤒 مريض حمى;😷 كمامه;🤓 ذكي;🧐 فحص;😮 دهشه;🤤 جوع',
  'أيدي وناس': '👍 اعجاب موافق;👎 رفض;👏 تصفيق;🙏 دعاء شكرا رجاء;💪 قوه;👌 تمام;'
      '🤝 مصافحه اتفاق;✌️ نصر;🤞 امل;👋 سلام تحيه;✋ كف توقف;☝️ واحد تنبيه;'
      '👉 يمين اشاره;👈 يسار اشاره;👆 فوق;👇 تحت;✊ قبضه;🤲 دعاء;✍️ كتابه;'
      '👀 عيون نظر;👶 طفل;👦 ولد;👧 بنت;👨 رجل;👩 امراه;👴 جد;👵 جده;'
      '👨‍👩‍👧 عائله اسره;👨‍🏫 معلم;👨‍⚕️ طبيب دكتور;👨‍🍳 طباخ;👨‍🌾 مزارع;👷 عامل بناء;👮 شرطي',
  'قلوب ورموز': '❤️ قلب احمر حب;🧡 قلب برتقالي;💛 قلب اصفر;💚 قلب اخضر;💙 قلب ازرق;'
      '💜 قلب بنفسجي;🖤 قلب اسود;🤍 قلب ابيض;💔 قلب مكسور;💕 قلوب;💖 قلب لامع;'
      '✨ بريق;⭐ نجمه;🌟 نجمه لامعه;💫 دوار;🔥 نار حريق عرض;💥 انفجار;💯 مئه;'
      '✅ صح تم;❌ خطا;❓ سؤال;❗ تعجب تنبيه;⚠️ تحذير;🚫 ممنوع;♻️ تدوير;'
      '➡️ سهم يمين;⬅️ سهم يسار;⬆️ سهم فوق;⬇️ سهم تحت;🔴 دائره حمراء;'
      '🟢 دائره خضراء;🔵 دائره زرقاء;🆕 جديد;🆓 مجاني;🔝 الاعلى;©️ حقوق',
  'مناسبات': '🎉 احتفال;🎊 زينه;🎁 هديه;🎂 كيك ميلاد;🎈 بالون;🏆 كاس فوز;'
      '🥇 ذهبيه اول;🥈 فضيه;🥉 برونزيه;🏅 ميداليه;🎓 تخرج;💍 خاتم زواج خطوبه;'
      '👰 عروس;🤵 عريس;💐 باقه ورد;🌙 هلال رمضان;🕌 مسجد;🕋 كعبه حج;📿 مسبحه;'
      '🤲 عيد دعاء;🏮 فانوس رمضان;🐑 خروف عيد;🎆 العاب ناريه;🎤 مايك;🎵 موسيقى;🥁 طبل',
  'تجارة وعمل': '📢 اعلان;📣 مكبر صوت;💰 مال فلوس;💵 دولار نقود;💳 بطاقه دفع;'
      '🏷️ سعر تخفيض;🛒 عربه تسوق;🛍️ تسوق;🏪 متجر محل;🏬 مول;🏢 شركه;🏭 مصنع;'
      '🏦 بنك;🚚 توصيل شحن;📦 طرد;📞 هاتف اتصال;📱 موبايل;💻 كمبيوتر;🖨️ طابعه;'
      '📷 كاميرا;🎥 فيديو;📺 تلفزيون;📰 جريده خبر;📊 رسم بياني;📈 ارتفاع;📉 انخفاض;'
      '📅 تاريخ موعد;⏰ منبه وقت;📍 موقع عنوان;✉️ رساله بريد;🔗 رابط;🔔 جرس تنبيه;'
      '💡 فكره;🔑 مفتاح;🔒 قفل;🔧 صيانه;🔨 مطرقه;⚙️ اعدادات;✂️ مقص حلاقه',
  'تعليم وصحة': '📚 كتب;📖 كتاب;✏️ قلم رصاص;🖊️ قلم;📝 ملاحظه;🏫 مدرسه;🎒 شنطه;'
      '📐 مسطره هندسه;🔬 مجهر علوم;🌐 انترنت عالم;🏥 مستشفى;💊 دواء صيدليه;'
      '💉 حقنه تطعيم;🩺 سماعه طبيب;🩸 دم تبرع;🦷 اسنان;👓 نظارات',
  'طعام': '☕ قهوه شاي;🍵 شاي;🥤 عصير مشروب;🥛 لبن حليب;💧 ماء;🍞 خبز عيش;'
      '🥖 مخبز;🍔 برجر;🍕 بيتزا;🍟 بطاطس;🌯 شاورما;🥙 ساندوتش;🍗 دجاج;🍖 لحم;'
      '🐟 سمك;🥗 سلطه;🍲 طبخ مرق;🍚 ارز;🍰 حلوى;🧁 كب كيك;🍩 دونات;🍫 شوكولاته;'
      '🍦 ايسكريم;🍯 عسل;🌴 تمر نخله;🍉 بطيخ;🍌 موز;🍊 برتقال;🥭 مانجو;🍎 تفاح;'
      '🍇 عنب;🍅 طماطم;🧅 بصل;🌶️ شطه',
  'طبيعة وسفر': '🌹 ورده;🌸 زهره;🌻 دوار الشمس;🌿 نبات;🌳 شجره;🌾 قمح زراعه;☀️ شمس;'
      '🌤️ طقس;🌧️ مطر خريف;🌊 بحر نيل موج;⛰️ جبل;🏜️ صحراء;🐪 جمل;🐄 بقره;'
      '🐐 ماعز;🐎 حصان;🦁 اسد;🕊️ حمامه سلام;🚗 سياره;🚌 باص;🛺 ركشه;🏍️ موتر;'
      '🚜 جرار;✈️ طائره سفر;🚢 سفينه;🏠 بيت منزل;🏨 فندق;🗺️ خريطه;🌍 ارض افريقيا;'
      '⚽ كره قدم;🏀 سله;🏋️ رياضه',
  'أعلام': '🇸🇩 السودان;🇪🇬 مصر;🇸🇦 السعوديه;🇦🇪 الامارات;🇶🇦 قطر;🇰🇼 الكويت;'
      '🇴🇲 عمان;🇧🇭 البحرين;🇾🇪 اليمن;🇯🇴 الاردن;🇵🇸 فلسطين;🇱🇧 لبنان;'
      '🇸🇾 سوريا;🇮🇶 العراق;🇱🇾 ليبيا;🇹🇳 تونس;🇩🇿 الجزائر;🇲🇦 المغرب;'
      '🇸🇸 جنوب السودان;🇹🇩 تشاد;🇪🇹 اثيوبيا;🇪🇷 اريتريا;🇹🇷 تركيا',
};

String _normalize(String s) => s
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي')
    .trim();

Future<String?> pickEmoji(BuildContext context) => showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const EmojiKeyboard(),
    );

class EmojiKeyboard extends StatefulWidget {
  const EmojiKeyboard({super.key});

  @override
  State<EmojiKeyboard> createState() => _EmojiKeyboardState();
}

class _EmojiKeyboardState extends State<EmojiKeyboard> {
  String _category = _data.keys.first;
  String _query = '';

  List<(String, String)> _items(String category) => [
        for (final item in _data[category]!.split(';'))
          (
            item.substring(0, item.indexOf(' ')),
            item.substring(item.indexOf(' ') + 1),
          ),
      ];

  List<String> get _visible {
    final q = _normalize(_query);
    if (q.isEmpty) return [for (final e in _items(_category)) e.$1];
    return {
      for (final c in _data.keys)
        for (final e in _items(c))
          if (_normalize('${e.$2} $c').contains(q)) e.$1,
    }.toList();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final list = _visible;
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SizedBox(
        height: media.size.height * 0.45,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'ابحث: قلب، مطعم، السودان...',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? const Center(child: Text('لا توجد نتائج'))
                  : GridView.count(
                      crossAxisCount: 7,
                      children: [
                        for (final e in list)
                          InkWell(
                            onTap: () => Navigator.pop(context, e),
                            child: Center(
                              child: Text(e,
                                  style: const TextStyle(fontSize: 28)),
                            ),
                          ),
                      ],
                    ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final c in _data.keys)
                    Padding(
                      padding: const EdgeInsets.all(4),
                      child: ChoiceChip(
                        label: Text('${_items(c).first.$1} $c'),
                        selected: _query.isEmpty && c == _category,
                        onSelected: (_) => setState(() => _category = c),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
