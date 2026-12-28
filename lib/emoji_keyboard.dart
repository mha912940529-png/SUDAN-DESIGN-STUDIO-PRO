import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  'إيماءات ومشاعر': '🤭 ضحكه خفيه;🫢 مفاجاه;🫡 تحيه احترام;🤨 استغراب;😐 محايد;😶 صامت;🙄 ملل;😬 توتر;'
      '🤥 كذب;😪 نعاس;🤧 عطاس;🥴 دوخه;😵 دوار;🤠 قبعه;🥸 تنكر;😈 شرير;👻 شبح;💀 جمجمه;'
      '🤖 روبوت;👽 فضائي;💩 ظريف;🙈 لا ارى;🙉 لا اسمع;🙊 لا اتكلم;😺 قط سعيد;😻 قط حب;'
      '🫶 قلب يدين;🤌 اشاره;🤙 اتصل;👊 لكمه;🤜 قبضه;🙌 فرح;👐 ايدي;🫵 انت',
  'إعلام وصحافة': '📰 صحيفه;🗞️ جرائد;🎙️ مايك استوديو;📡 بث قمر;🎬 تصوير;📸 صوره فلاش;🔴 مباشر;'
      '🗣️ متحدث;💬 تعليق;💭 تفكير;🗯️ غضب;📋 لوحه;🗂️ ملفات;📁 مجلد;📑 فهرس;🔖 علامه;'
      '🖋️ ريشه;✒️ قلم حبر;🖍️ تلوين;🔍 بحث;🔎 تدقيق;📌 دبوس;📎 مشبك;🧾 ايصال;⚖️ عدل ميزان;'
      '🏛️ برلمان حكومه;🗳️ انتخابات;🤳 سيلفي;🎞️ فيلم;📻 راديو;⏺️ تسجيل;▶️ تشغيل;⏸️ ايقاف',
  'أشكال ورموز': '⬛ مربع اسود;⬜ مربع ابيض;🟥 مربع احمر;🟧 برتقالي;🟨 اصفر;🟩 اخضر;🟦 ازرق;🟪 بنفسجي;'
      '🔺 مثلث;🔻 مثلث مقلوب;🔶 معين برتقالي;🔷 معين ازرق;⚫ دائره سوداء;⚪ دائره بيضاء;🟡 دائره صفراء;'
      '🟣 دائره بنفسجيه;✔️ علامه صح;✖️ ضرب;➕ زائد;➖ ناقص;➗ قسمه;♾️ لانهايه;💲 دولار;'
      '↗️ صعود;↘️ هبوط;🔄 تحديث;🔁 تكرار;⤴️ منعطف;⤵️ نزول;🔜 قريبا;🔛 تشغيل;🆗 موافق;🆘 نجده;'
      '1️⃣ واحد;2️⃣ اثنان;3️⃣ ثلاثه;4️⃣ اربعه;5️⃣ خمسه;#️⃣ وسم;*️⃣ نجمه',
  'أدوات ومهن': '🛠️ ادوات;🪛 مفك;🪚 منشار;🧰 صندوق عده;🧱 طوب بناء;🏗️ رافعه;🚧 اشغال;⛑️ خوذه;'
      '🧹 نظافه;🧺 غسيل;🧴 عنايه;💈 حلاق;💇 قص شعر;💅 تجميل;💄 مكياج;👗 فستان;👔 قميص;'
      '🧵 خياطه;🪡 ابره;🛋️ اثاث;🛏️ سرير;🚿 سباكه;🔌 كهرباء;🔋 بطاريه;💾 حفظ;🖥️ شاشه;'
      '⌚ ساعه;🎧 سماعه;🖼️ لوحه;🎨 رسم الوان;🖌️ فرشاه;📏 مسطره',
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

const _recentKey = 'recent_emoji';
const _recent = 'الأحدث';

int get emojiCount => _data.values.fold(0, (n, v) => n + v.split(';').length);

Future<String?> pickEmoji(BuildContext context) => showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF151A22),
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
  List<String> _used = [];

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      if (mounted) {
        setState(() => _used = prefs.getStringList(_recentKey) ?? []);
      }
    });
  }

  Future<void> _choose(String emoji) async {
    Navigator.pop(context, emoji);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        _recentKey, [emoji, ..._used.where((e) => e != emoji)].take(28).toList());
  }

  List<(String, String)> _items(String category) => [
        for (final item in _data[category]!.split(';'))
          (
            item.substring(0, item.indexOf(' ')),
            item.substring(item.indexOf(' ') + 1),
          ),
      ];

  List<String> get _visible {
    final q = _normalize(_query);
    if (q.isEmpty) {
      return _category == _recent
          ? _used
          : [for (final e in _items(_category)) e.$1];
    }
    return {
      for (final c in _data.keys)
        for (final e in _items(c))
          if (_normalize('${e.$2} $c').contains(q)) e.$1,
    }.toList();
  }

  Widget _tab(String name, String icon) {
    final on = _query.isEmpty && name == _category;
    return Tooltip(
      message: name,
      child: InkWell(
        key: ValueKey('emoji-tab-$name'),
        onTap: () => setState(() => _category = name),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 42,
          height: 40,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: on ? const Color(0xFF1E6BFF) : const Color(0xFF1D2540),
              borderRadius: BorderRadius.circular(12)),
          child: Text(icon, style: const TextStyle(fontSize: 20)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final list = _visible;
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SafeArea(
        child: SizedBox(
          height: media.size.height * 0.5,
          child: Column(
            children: [
              Row(children: [
                IconButton(
                    tooltip: 'رجوع',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back, color: Colors.white)),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(0, 8, 10, 6),
                    child: TextField(
                      onChanged: (v) => setState(() => _query = v),
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search, color: Colors.white54),
                        hintText: 'ابحث: قلب، مطعم، السودان...',
                        hintStyle: TextStyle(color: Colors.white38),
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                ),
              ]),
              SizedBox(
                height: 40,
                child: ListView(
                  key: const ValueKey('emoji-tabs'),
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  children: [
                    _tab(_recent, '🕘'),
                    for (final c in _data.keys) _tab(c, _items(c).first.$1),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(6),
                child: Text(
                    _query.isEmpty
                        ? '$_category • ${list.length}'
                        : 'نتائج البحث • ${list.length}',
                    style:
                        const TextStyle(color: Colors.white70, fontSize: 12)),
              ),
              Expanded(
                child: list.isEmpty
                    ? Center(
                        child: Text(
                            _query.isEmpty
                                ? 'ما تستخدمه يظهر هنا'
                                : 'لا توجد نتائج',
                            style: const TextStyle(color: Colors.white54)))
                    : GridView.count(
                        crossAxisCount: 6,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        mainAxisSpacing: 6,
                        crossAxisSpacing: 6,
                        children: [
                          for (final e in list)
                            Material(
                              color: const Color(0xFF1D2540),
                              borderRadius: BorderRadius.circular(12),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => _choose(e),
                                child: Center(
                                  child: Text(e,
                                      style: const TextStyle(fontSize: 28)),
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
