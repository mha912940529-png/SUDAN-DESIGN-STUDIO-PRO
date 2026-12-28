// دليل القصاصات: 15 تصنيفاً، لكل منها 5 تخطيطات × 8 مظاهر ورق = 40 قالباً
//
// صيغة التخطيط: أول رقم نسبة الارتفاع للعرض، ثم كتل منفصلة بفاصلة منقوطة.
// الحرف نوع الكتلة، وبعده x y w h منسوبة لمساحة الورقة، ثم خيار (عدد الأعمدة).
// H عنوان، S فرعي، B متن، P صورة، R خط أفقي، V خط رأسي، K شريط بعنوان،
// N رقم كبير، D تاريخ، C تعليق صورة، A اسم، Q علامة اقتباس، X إطار،
// O ختم دائري، T جدول

part 'styles.dart';

const clipsPerCategory = 40;
const clipLayouts = 5;

enum PaperEdge { straight, torn, tornBottom, tornEnds, tornSides, zigzag, dashed, wavy }

class Look {
  const Look(this.edge, this.paper, this.accent, this.font,
      {this.fold = 0,
      this.layers = 0,
      this.age = false,
      this.tape = false,
      this.second = 0,
      this.palette = 0});
  final PaperEdge edge;
  final int paper, accent, second, palette;
  final String font;
  // 0 بلا، 1 طية أفقية، 2 رأسية، 3 متقاطعة، 4 زاوية مثنية
  final int fold;
  final int layers;
  final bool age, tape;
}

const _white = 0xFFFFFFFF;
const _cream = 0xFFFBF5E6;
const _news = 0xFFEDEBE4;
const _aged = 0xFFE8D6AC;
const _tan = 0xFFD9C08F;
const _rose = 0xFFFDE9E4;
const _sky = 0xFFE8F1FB;
const _mint = 0xFFE9F5E6;
const _night = 0xFF1C2333;

const _red = 0xFFB3261E;
const _black = 0xFF1A1A1A;
const _navy = 0xFF0B2A6F;
const _blue = 0xFF0F52D9;
const _green = 0xFF13663A;
const _gold = 0xFF9A7410;
const _maroon = 0xFF7A1630;
const _teal = 0xFF0F6C7A;
const _orange = 0xFFC75A0A;
const _purple = 0xFF53209E;
const _brown = 0xFF5A3A1A;
const _lemon = 0xFFFFD54F;

const _plain = <Look>[
  Look(PaperEdge.straight, _white, _red, 'Cairo'),
  Look(PaperEdge.torn, _cream, _black, 'Amiri'),
  Look(PaperEdge.tornBottom, _news, _navy, 'Tajawal'),
  Look(PaperEdge.zigzag, _white, _green, 'Almarai'),
  Look(PaperEdge.straight, _cream, _maroon, 'Aref Ruqaa', tape: true),
  Look(PaperEdge.tornSides, _sky, _blue, 'Changa'),
  Look(PaperEdge.dashed, _rose, _purple, 'Reem Kufi'),
  Look(PaperEdge.tornEnds, _mint, _teal, 'El Messiri', fold: 4),
];

const _torn = <Look>[
  Look(PaperEdge.torn, _white, _red, 'Cairo'),
  Look(PaperEdge.tornBottom, _cream, _black, 'Amiri', tape: true),
  Look(PaperEdge.tornEnds, _news, _navy, 'Tajawal'),
  Look(PaperEdge.tornSides, _white, _green, 'Almarai'),
  Look(PaperEdge.torn, _aged, _brown, 'Aref Ruqaa', age: true),
  Look(PaperEdge.tornEnds, _sky, _blue, 'Changa', tape: true),
  Look(PaperEdge.torn, _rose, _maroon, 'El Messiri', layers: 1),
  Look(PaperEdge.tornSides, _tan, _black, 'Reem Kufi', age: true),
];

const _folded = <Look>[
  Look(PaperEdge.straight, _white, _red, 'Cairo', fold: 1),
  Look(PaperEdge.straight, _cream, _black, 'Amiri', fold: 2),
  Look(PaperEdge.straight, _news, _navy, 'Tajawal', fold: 3),
  Look(PaperEdge.straight, _white, _green, 'Almarai', fold: 4),
  Look(PaperEdge.tornBottom, _aged, _brown, 'Aref Ruqaa', fold: 1, age: true),
  Look(PaperEdge.zigzag, _sky, _blue, 'Changa', fold: 2),
  Look(PaperEdge.torn, _cream, _maroon, 'El Messiri', fold: 3),
  Look(PaperEdge.straight, _rose, _purple, 'Reem Kufi', fold: 4, layers: 1),
];

const _old = <Look>[
  Look(PaperEdge.torn, _aged, _black, 'Amiri', age: true),
  Look(PaperEdge.straight, _tan, _brown, 'Aref Ruqaa', age: true),
  Look(PaperEdge.tornBottom, _aged, _maroon, 'Lateef', age: true, fold: 1),
  Look(PaperEdge.tornSides, _cream, _brown, 'Scheherazade New', age: true),
  Look(PaperEdge.zigzag, _aged, _black, 'Reem Kufi', age: true),
  Look(PaperEdge.tornEnds, _tan, _black, 'Noto Naskh Arabic', age: true, fold: 3),
  Look(PaperEdge.torn, _news, _navy, 'Markazi Text', age: true, fold: 4),
  Look(PaperEdge.straight, _aged, _green, 'Amiri', age: true, fold: 2, tape: true),
];

const _layered = <Look>[
  Look(PaperEdge.torn, _white, _red, 'Cairo', layers: 2),
  Look(PaperEdge.straight, _cream, _black, 'Amiri', layers: 3),
  Look(PaperEdge.tornBottom, _news, _navy, 'Tajawal', layers: 2, tape: true),
  Look(PaperEdge.zigzag, _white, _green, 'Almarai', layers: 2),
  Look(PaperEdge.torn, _aged, _brown, 'Aref Ruqaa', layers: 3, age: true),
  Look(PaperEdge.straight, _sky, _blue, 'Changa', layers: 2, fold: 4),
  Look(PaperEdge.tornEnds, _rose, _maroon, 'El Messiri', layers: 3),
  Look(PaperEdge.tornSides, _mint, _teal, 'Reem Kufi', layers: 2),
];

const _bold = <Look>[
  Look(PaperEdge.straight, _white, _red, 'Cairo'),
  Look(PaperEdge.torn, _white, _green, 'Changa'),
  Look(PaperEdge.zigzag, _cream, _blue, 'Tajawal'),
  Look(PaperEdge.tornBottom, _news, _orange, 'Almarai'),
  Look(PaperEdge.straight, _night, _lemon, 'Cairo'),
  Look(PaperEdge.tornSides, _rose, _maroon, 'Lalezar'),
  Look(PaperEdge.straight, _mint, _teal, 'Changa', tape: true),
  Look(PaperEdge.torn, _sky, _navy, 'El Messiri', layers: 1),
];

const _glossy = <Look>[
  Look(PaperEdge.straight, _white, _maroon, 'El Messiri'),
  Look(PaperEdge.straight, _night, _lemon, 'Reem Kufi'),
  Look(PaperEdge.straight, _rose, _purple, 'Tajawal', tape: true),
  Look(PaperEdge.wavy, _white, _teal, 'Almarai'),
  Look(PaperEdge.straight, _cream, _gold, 'Aref Ruqaa', layers: 1),
  Look(PaperEdge.straight, _sky, _blue, 'Cairo', fold: 4),
  Look(PaperEdge.tornBottom, _white, _orange, 'Changa'),
  Look(PaperEdge.dashed, _mint, _green, 'IBM Plex Sans Arabic'),
];

class ClipCategory {
  const ClipCategory(
      this.name, this.looks, this.layouts, this.labels, this.titles, this.subs,
      {this.bleed = false,
      this.strip = false,
      this.page = false,
      this.samples = const {}});
  // بلا هامش، شريط ترويسة عريض، خلفية تملأ الصفحة
  final bool bleed, strip, page;
  final Map<String, List<String>> samples;
  final String name;
  final List<Look> looks;
  final List<String> layouts;
  // عناوين الأشرطة والأختام، ثم العناوين، ثم الفرعية
  final List<String> labels, titles, subs;
}

const _paperCategories = <ClipCategory>[
  ClipCategory('قصاصات الأخبار', _plain, [
    '1.1;K0 0 1 .13;H0 .16 1 .22;S0 .39 1 .09;P0 .51 .46 .49;B.5 .51 .5 .49 1',
    '.8;H0 0 1 .24;R0 .26 1 .02;D0 .29 1 .07;B0 .39 1 .61 3',
    '1.3;P0 0 1 .46;K.55 .42 .45 .1;H0 .55 1 .17;B0 .74 1 .26 2',
    '.75;P0 0 .4 1;K.45 0 .55 .15;H.45 .18 .55 .36;B.45 .57 .55 .43 1',
    '1.4;K0 0 1 .09;H0 .12 1 .14;B0 .29 .48 .71 1;V.5 .29 .001 .71;S.52 .29 .48 .12;B.52 .43 .48 .57 1',
  ], ['خبر عاجل', 'أخبار اليوم', 'محليات', 'متابعات'], [
    'المدينة تطلق مبادرة جديدة للتشجير',
    'افتتاح مكتبة عامة وسط الحي',
    'انطلاق معرض الكتاب هذا الأسبوع',
    'خطة لتحسين مياه الشرب في القرى',
    'طلاب الجامعة يبتكرون جهازاً موفراً',
    'سوق المزارعين يفتح أبوابه غداً',
    'حملة واسعة لنظافة الشوارع',
    'محطة حافلات حديثة تدخل الخدمة',
  ], [
    'المشروع يستمر على ثلاث مراحل',
    'إقبال كبير من الأهالي في اليوم الأول',
    'المنظمون يدعون الجميع للمشاركة',
    'العمل يبدأ مطلع الشهر القادم',
  ]),
  ClipCategory('قصاصات المقالات', _plain, [
    '1.35;K.6 0 .4 .07;H0 .1 1 .13;A0 .25 1 .05;R0 .32 1 .01;B0 .35 1 .65 2',
    '1.2;H0 0 1 .16;A.5 .18 .5 .05;Q0 .17 .16 .1;B0 .28 .48 .72 1;B.52 .28 .48 .72 1',
    '1.4;P.64 0 .36 .2;K0 0 .6 .07;H0 .09 .6 .11;R0 .23 1 .01;B0 .26 1 .74 3',
    '1;V.97 0 .03 1;K0 0 .93 .1;H0 .13 .93 .2;S0 .35 .93 .09;B0 .47 .93 .53 2',
    '1.5;X0 0 1 1;H.05 .04 .9 .12;A.05 .18 .9 .05;P.05 .26 .9 .3;B.05 .6 .9 .36 2',
  ], ['رأي', 'مقال', 'وجهة نظر', 'تأملات'], [
    'القراءة عادة تصنع الفرق',
    'مدينتنا كما نحلم بها',
    'في فضل العمل التطوعي',
    'الحرف اليدوية ذاكرة تمشي',
    'لماذا نحتاج إلى الحدائق',
    'التعليم يبدأ من البيت',
    'عن الصبر وطول الطريق',
    'حين يتحدث الكبار',
  ], [
    'قراءة هادئة في شأن يهم الجميع',
    'خواطر من دفتر الأسبوع',
    'ما تعلمناه من التجربة',
    'أسئلة تبحث عن إجابة',
  ]),
  ClipCategory('العناوين الرئيسية', _bold, [
    '.45;H0 0 1 .7;S0 .74 1 .26',
    '.55;K.62 0 .38 .22;H0 .26 1 .5;R0 .8 1 .03;S0 .85 1 .15',
    '.5;V.96 0 .04 1;H0 0 .92 .66;S0 .7 .92 .3',
    '.6;R0 0 1 .04;H0 .1 1 .52;R0 .66 1 .015;S0 .72 .66 .24;D.68 .72 .32 .24',
    '.65;O0 0 .24 .36;H.27 0 .73 .66;K0 .72 1 .28',
  ], ['عاجل', 'حصرياً', 'الآن', 'هام'], [
    'خطوة كبيرة نحو الغد',
    'بشرى سارة للمزارعين',
    'اتفاق على بدء المشروع',
    'الأمطار تنعش الموسم',
    'عودة الدراسة في موعدها',
    'إنجاز جديد لشباب المدينة',
    'الأسواق تستعد للعيد',
    'افتتاح الطريق أمام الحركة',
  ], [
    'التفاصيل الكاملة في الصفحة الثالثة',
    'بعد انتظار طويل من الأهالي',
    'والعمل ينطلق خلال أيام',
    'وسط ترحيب واسع',
  ]),
  ClipCategory('ترويسات الصحف', _plain, [
    '.34;R0 0 1 .03;H0 .08 1 .56;R0 .68 1 .015;D0 .73 .5 .2;S.5 .73 .5 .2',
    '.36;X0 0 1 1;O.03 .12 .18 .76;H.24 .08 .72 .56;S.24 .68 .72 .22',
    '.4;S0 0 1 .16;H0 .18 1 .52;K0 .76 1 .24',
    '.32;K.72 0 .28 1;H0 0 .68 .62;R0 .66 .68 .02;D0 .72 .68 .26',
    '.42;O.82 0 .18 .42;O0 0 .18 .42;H.2 0 .6 .5;R0 .56 1 .03;S0 .63 .55 .16;D.55 .63 .45 .16;R0 .84 1 .015',
  ], ['يومية', 'أسبوعية', 'شاملة', 'مستقلة'], [
    'صحيفة المدينة',
    'صوت الحي',
    'الفجر الجديد',
    'أنباء الأسبوع',
    'منبر الثقافة',
    'الميدان',
    'رسالة الغد',
    'البيان المحلي',
  ], [
    'جريدة الجميع',
    'خبر صادق ورأي حر',
    'نقرأ الواقع ونكتب المستقبل',
    'منكم وإليكم',
  ]),
  ClipCategory('أعمدة الصحف', _plain, [
    '2.2;K0 0 1 .06;H0 .08 1 .09;A0 .18 1 .03;R0 .23 1 .004;B0 .25 1 .75 1',
    '2;P0 0 1 .2;C0 .21 1 .04;H0 .27 1 .09;B0 .38 1 .62 1',
    '1.6;H0 0 1 .1;A0 .11 1 .04;B0 .18 .47 .82 1;V.5 .18 .002 .82;B.53 .18 .47 .82 1',
    '2.4;X0 0 1 1;O.28 .02 .44 .13;H.06 .17 .88 .07;B.06 .26 .88 .72 1',
    '1.8;H0 0 1 .09;B0 .11 1 .33 1;Q0 .46 1 .06;S0 .52 1 .11;R0 .65 1 .005;B0 .67 1 .33 1',
  ], ['عمود اليوم', 'نافذة', 'بهدوء', 'من الواقع'], [
    'حديث الصباح',
    'كلمة في وقتها',
    'على الطريق',
    'أوراق متناثرة',
    'نبض الشارع',
    'ما وراء الخبر',
    'ملح الكلام',
    'خارج الصندوق',
  ], [
    'ليست كل الحكايات تُروى',
    'الفكرة الصغيرة قد تكبر',
    'نكتب لنفهم',
    'وللحديث بقية',
  ]),
  ClipCategory('قصاصات المجلات', _glossy, [
    '1.35;P0 0 1 .68;K0 .04 .42 .08;H.04 .7 .92 .18;S.04 .89 .92 .09',
    '1.3;H0 0 1 .16;S0 .17 1 .07;P0 .27 1 .45;B0 .76 1 .24 2',
    '.8;P0 0 .5 1;K.55 .02 .3 .1;H.54 .16 .46 .32;S.54 .5 .46 .12;B.54 .65 .46 .35 1',
    '1.4;N0 0 .3 .2;H.33 .02 .67 .17;R0 .22 1 .008;B0 .25 .48 .4 1;P.52 .25 .48 .4;P0 .69 .48 .31;B.52 .69 .48 .31 1',
    '1.2;X0 0 1 1;P.06 .05 .88 .52;O.62 .46 .26 .2;H.06 .64 .88 .2;S.06 .86 .88 .09',
  ], ['ملف العدد', 'منوعات', 'أسلوب حياة', 'لقاء'], [
    'ألوان من تراثنا',
    'رحلة إلى الطبيعة',
    'بيتك أجمل',
    'مطبخ الأسرة',
    'وجوه ملهمة',
    'عالم الحرف',
    'صيف منعش',
    'حكايات المكان',
  ], [
    'ملف مصور من صفحات العدد',
    'أفكار بسيطة تصنع الفرق',
    'جولة مع فريق المجلة',
    'اكتشف التفاصيل',
  ]),
  ClipCategory('قصاصات الصور الصحفية', _plain, [
    '.85;P0 0 1 .84;C0 .86 1 .14',
    '1.15;K.55 0 .45 .08;P0 .1 1 .68;H0 .8 1 .12;C0 .92 1 .08',
    '.7;P0 0 .49 .82;P.51 0 .49 .82;C0 .85 .49 .15;C.51 .85 .49 .15',
    '1.25;P0 0 1 .56;P0 .58 .32 .28;P.34 .58 .32 .28;P.68 .58 .32 .28;C0 .88 1 .12',
    '1.1;H0 0 1 .11;P0 .13 .66 .87;C.69 .13 .31 .3;V.69 .46 .002 .54;A.71 .9 .29 .08;B.71 .46 .29 .42 1',
  ], ['بالصورة', 'لقطة', 'عدسة الأسبوع', 'مشهد'], [
    'لحظة من قلب الحدث',
    'صباح المدينة',
    'فرحة الافتتاح',
    'أيادٍ تعمل',
    'ألوان السوق',
    'ضفاف النيل عند الغروب',
    'براءة واجتهاد',
    'ملتقى الأحبة',
  ], [
    'تصوير: قسم التصوير',
    'من أرشيف الصحيفة',
    'جانب من الحضور',
    'المشهد كما التقطته العدسة',
  ]),
  ClipCategory('قصاصات الورق الممزق', _torn, [
    '.7;H0 .05 1 .4;S0 .5 1 .18;B0 .72 1 .28 2',
    '1.1;K.3 0 .4 .11;H0 .15 1 .2;P.1 .39 .8 .38;B0 .8 1 .2 1',
    '.45;H0 .08 1 .58;S0 .7 1 .3',
    '1.3;Q.4 0 .2 .11;H0 .14 1 .24;R.25 .41 .5 .008;B0 .45 1 .45 1;A0 .92 1 .08',
    '.9;P0 0 .42 1;H.46 .02 .54 .34;B.46 .4 .54 .6 1',
  ], ['قصاصة', 'من الأرشيف', 'للذكرى', 'احتفظ بها'], [
    'ورقة من دفتر الأيام',
    'خبر يستحق الحفظ',
    'لا تنسوا الموعد',
    'كانت لنا ذكرى',
    'رسالة قصيرة',
    'من هنا بدأت الحكاية',
    'سطور لا تمحى',
    'إلى من يهمه الأمر',
  ], [
    'قُصّت من عدد قديم',
    'كلمات بقيت في البال',
    'نحتفظ بها للأجيال',
    'تفاصيل صغيرة ومعنى كبير',
  ]),
  ClipCategory('قصاصات الورق المطوي', _folded, [
    '1.4;H0 0 1 .14;D0 .15 1 .05;R0 .22 1 .008;B0 .25 1 .75 2',
    '1;K0 0 1 .12;H0 .15 1 .2;P0 .39 .48 .61;B.52 .39 .48 .61 1',
    '.75;H0 0 .6 .34;S0 .38 .6 .13;B0 .55 .6 .45 1;P.64 0 .36 1',
    '1.3;P0 0 1 .4;H0 .44 1 .15;S0 .6 1 .07;B0 .7 1 .3 2',
    '1.15;X0 0 1 1;O.36 .03 .28 .16;H.05 .22 .9 .18;R.2 .43 .6 .008;B.05 .47 .9 .49 2',
  ], ['نشرة', 'العدد الجديد', 'تنويه', 'ملحق'], [
    'ملحق خاص بالمناسبة',
    'دليل الأسرة للأسبوع',
    'برنامج المهرجان',
    'أخبار الحي في ورقة',
    'نشرة المدرسة',
    'مواعيد تهمك',
    'حصاد الشهر',
    'رسالة الجمعية',
  ], [
    'اطوها واحملها معك',
    'كل ما تحتاج معرفته',
    'بالتواريخ والأماكن',
    'إعداد أسرة التحرير',
  ]),
  ClipCategory('قصاصات الجرائد القديمة', _old, [
    '1.4;R0 0 1 .008;H0 .03 1 .12;D0 .17 1 .05;R0 .24 1 .006;B0 .27 1 .73 3',
    '1.15;X0 0 1 1;H.05 .04 .9 .17;P.05 .25 .42 .45;B.52 .25 .43 .45 1;B.05 .74 .9 .22 2',
    '.8;K0 0 1 .17;H0 .2 1 .27;S0 .49 1 .11;B0 .63 1 .37 3',
    '1.5;H0 0 1 .1;P.15 .13 .7 .34;C.15 .48 .7 .05;R0 .55 1 .006;B0 .58 .48 .42 1;V.5 .58 .002 .42;B.52 .58 .48 .42 1',
    '1;O.74 0 .26 .26;H0 .02 .7 .22;A0 .3 1 .07;Q0 .38 .14 .12;B0 .5 1 .5 2',
  ], ['من الزمن الجميل', 'أرشيف', 'زمان', 'عدد تاريخي'], [
    'أول قطار يصل المدينة',
    'الإذاعة تبدأ بثها المسائي',
    'سوق القرية في ثوبه الجديد',
    'المدرسة الأهلية تفتح فصولها',
    'وصول البريد بعد طول غياب',
    'ليلة من ليالي الفن',
    'فيضان هذا العام',
    'الحي يحتفل بضيوفه',
  ], [
    'من مراسلنا في المنطقة',
    'وقد حضر جمع غفير',
    'والثمن قرشان',
    'تفاصيل ما جرى أمس',
  ]),
  ClipCategory('قصاصات الإعلانات الصحفية', _bold, [
    '1;K0 0 1 .15;H0 .19 1 .28;S0 .49 1 .12;N.15 .64 .7 .22;D0 .89 1 .11',
    '.65;P0 0 .42 1;H.46 0 .54 .36;S.46 .39 .54 .16;N.46 .58 .54 .22;K.46 .84 .54 .16',
    '1.3;X0 0 1 1;O.34 .03 .32 .2;H.05 .26 .9 .2;P.12 .49 .76 .28;S.05 .8 .9 .08;D.05 .9 .9 .07',
    '.55;X0 0 1 1;O.03 .16 .24 .68;H.3 .08 .66 .46;S.3 .58 .66 .18;D.3 .78 .66 .14',
    '1.2;H0 0 1 .18;R.1 .2 .8 .012;B0 .24 1 .34 1;T0 .62 1 .24;K0 .88 1 .12',
  ], ['إعلان', 'عرض خاص', 'فرصة', 'إعلان مبوب'], [
    'افتتاح محل جديد',
    'تخفيضات نهاية الموسم',
    'دورات تدريبية للشباب',
    'شقة للإيجار',
    'وظائف شاغرة',
    'مطعم العائلة يرحب بكم',
    'صيانة الأجهزة المنزلية',
    'معرض الأثاث السنوي',
  ], [
    'جودة عالية وأسعار مناسبة',
    'للاستفسار زورونا في الموقع',
    'المقاعد محدودة',
    'خدمة سريعة ومضمونة',
  ]),
  ClipCategory('قصاصات الاقتباسات والتصريحات', _glossy, [
    '.75;Q0 0 .2 .24;H.05 .2 .9 .48;R.35 .72 .3 .012;A0 .76 1 .12;S0 .88 1 .12',
    '1.2;P.3 0 .4 .34;Q.74 .24 .2 .14;H0 .4 1 .36;A0 .8 1 .1;S0 .9 1 .08',
    '.6;V.95 0 .05 1;H0 .03 .9 .62;A0 .7 .9 .16;S0 .86 .9 .13',
    '1;X0 0 1 1;K.25 .04 .5 .12;H.07 .22 .86 .44;Q.07 .66 .16 .14;A.28 .72 .65 .09;S.28 .83 .65 .09',
    '.5;P0 0 .34 1;Q.84 0 .16 .26;H.38 .18 .62 .52;A.38 .76 .62 .14',
  ], ['تصريح', 'قالوا', 'من أقوالهم', 'كلمة'], [
    'العمل الجماعي سر كل نجاح',
    'سنبدأ بما نملك ولن ننتظر',
    'أبناؤنا هم رأس المال الحقيقي',
    'الثقافة جسر يجمع الناس',
    'من يزرع اليوم يحصد غداً',
    'أبوابنا مفتوحة لكل فكرة',
    'المعرفة حق للجميع',
    'لا مستحيل مع الإصرار',
  ], [
    'خلال لقاء مع الصحيفة',
    'في ختام الملتقى',
    'أثناء حفل التكريم',
    'في حوار خاص',
  ]),
  ClipCategory('قصاصات الصفحات والأرقام والتواريخ', _plain, [
    '.3;N0 0 .18 1;V.21 .1 .002 .8;H.24 .05 .5 .55;D.24 .65 .5 .3;K.77 .2 .23 .6',
    '1;K0 0 1 .2;N.1 .22 .8 .5;H0 .73 1 .16;D0 .89 1 .11',
    '.22;R0 0 1 .05;D.66 .15 .34 .7;H.3 .12 .36 .76;N0 .12 .16 .76;R0 .95 1 .05',
    '.8;X0 0 1 1;H.05 .05 .9 .2;N.05 .28 .4 .44;V.5 .3 .004 .4;N.55 .28 .4 .44;D.05 .76 .9 .18',
    '.7;N.64 0 .36 .62;H0 .04 .6 .3;S0 .38 .6 .2;R0 .66 1 .012;T0 .71 1 .29',
  ], ['صفحة', 'العدد', 'التاريخ', 'الأسبوع'], [
    'أخبار محلية',
    'الرياضة',
    'الثقافة والفنون',
    'الاقتصاد',
    'المنوعات',
    'التعليم',
    'الصحة والأسرة',
    'الصفحة الأخيرة',
  ], [
    'السنة الأولى',
    'اثنتا عشرة صفحة',
    'طبعة المساء',
    'طبعة خاصة',
  ]),
  ClipCategory('قصاصات متعددة الطبقات', _layered, [
    '.9;K.55 0 .45 .12;H0 .16 1 .24;P0 .44 .52 .56;B.56 .44 .44 .56 1',
    '1.2;P0 0 1 .5;H.05 .54 .9 .18;S.05 .73 .9 .09;D.05 .86 .9 .08',
    '.7;H0 0 .62 .42;B0 .47 .62 .53 1;P.66 .08 .34 .84',
    '1;Q0 0 .16 .14;H0 .14 1 .3;R.2 .47 .6 .01;B0 .52 1 .34 2;A0 .9 1 .1',
    '1.1;O.7 0 .3 .25;K0 .04 .6 .11;H0 .2 .68 .24;P0 .48 1 .36;C0 .86 1 .14',
  ], ['ملف', 'تقرير', 'متابعة', 'خاص'], [
    'القصة من البداية',
    'ثلاث سنوات من العمل',
    'وجوه خلف الإنجاز',
    'خريطة الأنشطة',
    'ما الذي تغير',
    'يوم في المزرعة',
    'من الفكرة إلى الواقع',
    'أصوات من الحي',
  ], [
    'تقرير مصور',
    'إعداد قسم التحقيقات',
    'شهادات وصور',
    'الجزء الأول',
  ]),
  ClipCategory('القصاصات الرياضية', _bold, [
    '1.1;K0 0 1 .13;H0 .16 1 .2;P0 .4 1 .42;S0 .84 1 .08;D0 .93 1 .07',
    '.65;K.3 0 .4 .17;S0 .24 .32 .26;S.68 .24 .32 .26;N.34 .2 .32 .34;R0 .6 1 .012;H0 .65 1 .2;D0 .88 1 .12',
    '1.3;H0 0 1 .15;R0 .17 1 .012;T0 .22 1 .44;B0 .7 1 .3 2',
    '.8;P0 0 .46 1;O.36 .02 .2 .24;H.58 .02 .42 .4;S.5 .46 .5 .12;B.5 .62 .5 .38 1',
    '.5;N0 0 .22 .72;H.25 0 .75 .5;S.25 .54 .75 .18;K0 .78 1 .22',
  ], ['رياضة', 'من الملاعب', 'مباراة اليوم', 'بطولة الأحياء'], [
    'فوز مثير في الدقيقة الأخيرة',
    'انطلاق دوري الأحياء',
    'الناشئون يتألقون',
    'سباق الجري السنوي',
    'تعادل في مباراة القمة',
    'البطل يحتفظ بالكأس',
    'مدرب جديد للفريق',
    'الجماهير تملأ المدرجات',
  ], [
    'الفريق الأزرق',
    'الفريق الأحمر',
    'أداء قوي من الطرفين',
    'المواجهة القادمة بعد أسبوع',
  ]),
];

final clipCategories = <ClipCategory>[
  ..._paperCategories,
  ..._styleCategories,
];

const clipBodies = <String>[
  'شهدت المنطقة خلال الأيام الماضية نشاطاً ملحوظاً شارك فيه عدد من الأهالي والمتطوعين، حيث توزعت المهام على مجموعات صغيرة تعمل بروح واحدة. وأوضح القائمون على العمل أن المرحلة الأولى اكتملت في وقتها، وأن الأبواب مفتوحة لكل من يرغب في المساهمة.',
  'يرى كثير من المتابعين أن هذه الخطوة جاءت في وقتها المناسب، فالحاجة كانت واضحة منذ زمن طويل. ومع اكتمال التجهيزات يتوقع أن يلمس الناس أثرها في حياتهم اليومية، شرط أن يستمر الاهتمام والمتابعة وألا يتوقف العمل عند البداية.',
  'اكتب هنا نص الخبر أو المقال كاملاً. يمكنك تغيير هذا الكلام من زر تعديل القصاصة، وسيترتب النص داخل الأعمدة تلقائياً بخط واضح. أضف التفاصيل المهمة أولاً ثم ما يليها، واختم بما تريد أن يبقى في ذهن القارئ.',
];
const clipNames = ['بقلم: اسم الكاتب', 'اسم المتحدث', 'إعداد: اسم المحرر', 'تقرير: اسم المراسل'];
const clipDates = ['اليوم والتاريخ', 'العدد ١ - السنة الأولى', 'الأحد - طبعة الصباح', 'التاريخ: يُكتب هنا'];
const clipNumbers = ['١٢', '٥', '٣٠', '٢٥', '٧', '٤٨', '١٠٠', '٢'];
const clipScores = ['٣ - ١', '٢ - ٢', '١ - ٠', '٤ - ٢', '٠ - ٠', '٢ - ١'];
const clipItems = [
  'البند الأول|١٠\nالبند الثاني|٨\nالبند الثالث|٥',
  'الصنف الأول|٢٥\nالصنف الثاني|١٨\nالصنف الثالث|١٢',
];
const clipTeams = [
  'الفريق الأول|٩\nالفريق الثاني|٧\nالفريق الثالث|٤',
  'الفريق الأزرق|١٢\nالفريق الأحمر|١٠\nالفريق الأخضر|٦',
];

class ClipBlock {
  const ClipBlock(this.kind, this.x, this.y, this.w, this.h, this.columns);
  final String kind;
  final double x, y, w, h;
  final int columns;
}

class ClipDesign {
  ClipDesign._(this.id, this.category, this.look, this.aspect, this.blocks);
  final int id;
  final ClipCategory category;
  final Look look;
  // الارتفاع ÷ العرض
  final double aspect;
  final List<ClipBlock> blocks;

  String get name => '${category.name} ${id % clipsPerCategory + 1}';
  bool get hasPhoto => blocks.any((b) => b.kind == 'P');

  // النص المبدئي لكتلة، أو null إن لم تكن كتلة نصية
  String? sample(int index) {
    final n = id % clipsPerCategory;
    final kind = blocks[index].kind;
    // ترتيب الكتلة بين مثيلاتها حتى لا يتكرر النص داخل القالب
    final nth = blocks.take(index).where((b) => b.kind == kind).length;
    final turn = n ~/ clipLayouts + (n % clipLayouts) * 3 + nth;
    String of(List<String> list) => list[turn % list.length];
    final sports = category.name == 'القصاصات الرياضية';
    final own = category.samples[kind];
    if (own != null) return of(own);
    return switch (kind) {
      'H' || 'G' => of(category.titles),
      'S' || 'C' => of(category.subs),
      'B' => of(clipBodies),
      'K' || 'O' => of(category.labels),
      'A' => of(clipNames),
      'D' => of(clipDates),
      'N' => of(sports ? clipScores : clipNumbers),
      'T' => of(sports ? clipTeams : clipItems),
      'U' => of(_points),
      _ => null,
    };
  }
}

ClipDesign _parse(int id) {
  final category = clipCategories[id ~/ clipsPerCategory];
  final n = id % clipsPerCategory;
  final parts = category.layouts[n % clipLayouts].split(';');
  return ClipDesign._(
      id, category, category.looks[n ~/ clipLayouts], double.parse(parts.first), [
    for (final part in parts.skip(1))
      () {
        final v = part.substring(1).trim().split(' ').map(double.parse).toList();
        return ClipBlock(
            part[0], v[0], v[1], v[2], v[3], v.length > 4 ? v[4].toInt() : 1);
      }(),
  ]);
}

final List<ClipDesign> clipDesigns = List.generate(
    clipCategories.length * clipsPerCategory, _parse,
    growable: false);
