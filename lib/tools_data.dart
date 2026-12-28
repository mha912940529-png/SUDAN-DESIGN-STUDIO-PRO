class CanvasSize {
  const CanvasSize(this.name, this.w, this.h);
  final String name;
  final double w;
  final double h;
}

const a4 = CanvasSize('A4', 600, 850);
const square = CanvasSize('مربع', 600, 600);
const story = CanvasSize('ستوري', 450, 800);

// مرتبة: المحايدة ثم حسب دائرة الألوان
const palette = <int>[
  0xFF000000, 0xFF0E1116, 0xFF7F8C8D, 0xFFF5F0E1, 0xFFFFFFFF,
  0xFFC0392B, 0xFFE74C3C, 0xFFE67E22, 0xFFF1C40F, 0xFFD4AF37,
  0xFF795548, 0xFF007A3D, 0xFF2ECC71, 0xFF1ABC9C, 0xFF3498DB,
  0xFF2D7FF9, 0xFF1F3A93, 0xFF6C5CE7, 0xFF9B59B6, 0xFFE91E63,
];

// كل عائلة من الغامق إلى الفاتح
const colorFamilies = <String, List<int>>{
  'رمادي': [0xFF000000, 0xFF424242, 0xFF9E9E9E, 0xFFE0E0E0, 0xFFFFFFFF],
  'أحمر': [0xFF7F0000, 0xFFC62828, 0xFFF44336, 0xFFE57373, 0xFFFFCDD2],
  'برتقالي': [0xFFBF360C, 0xFFE65100, 0xFFFF9800, 0xFFFFB74D, 0xFFFFE0B2],
  'أصفر': [0xFFF57F17, 0xFFFBC02D, 0xFFFFEB3B, 0xFFFFF176, 0xFFFFF9C4],
  'أخضر': [0xFF1B5E20, 0xFF007A3D, 0xFF4CAF50, 0xFF81C784, 0xFFC8E6C9],
  'تركواز': [0xFF004D40, 0xFF00897B, 0xFF1ABC9C, 0xFF4DD0E1, 0xFFB2EBF2],
  'أزرق': [0xFF0B2A6F, 0xFF0F52D9, 0xFF2D7FF9, 0xFF64B5F6, 0xFFBBDEFB],
  'بنفسجي': [0xFF311B92, 0xFF5E35B1, 0xFF9B59B6, 0xFFB39DDB, 0xFFE1BEE7],
  'وردي': [0xFF880E4F, 0xFFC2185B, 0xFFE91E63, 0xFFF06292, 0xFFF8BBD0],
  'كحلي': [0xFF050A30, 0xFF0B2A6F, 0xFF243B55, 0xFF5C7AEA, 0xFFAEC1F5],
  'زيتوني': [0xFF33401A, 0xFF556B2F, 0xFF808000, 0xFFB5B35C, 0xFFE3E2B5],
  'عنابي': [0xFF3D0010, 0xFF6D071A, 0xFF800020, 0xFFB0435A, 0xFFE8B4BC],
  'بني وذهبي': [0xFF3E2723, 0xFF795548, 0xFFD4AF37, 0xFFC8AD7F, 0xFFF5F0E1],
};

// الألوان المتراكبة الجاهزة
const colorBlends = <String, List<int>>{
  'غروب': [0xFFFF512F, 0xFFF09819],
  'بحر': [0xFF2193B0, 0xFF6DD5ED],
  'زمرد': [0xFF11998E, 0xFF38EF7D],
  'ملكي': [0xFF141E30, 0xFF243B55],
  'بنفسج': [0xFF6C5CE7, 0xFF2D7FF9],
  'ورد': [0xFFEC008C, 0xFFFC6767],
  'ذهب': [0xFF8E6E2F, 0xFFF6E27A, 0xFFBF953F],
  'فضة': [0xFF757F9A, 0xFFF1F2F6, 0xFF8E9EAB],
  'نار': [0xFFB31217, 0xFFFF5E00, 0xFFFFD200],
  'ليل': [0xFF0F2027, 0xFF203A43, 0xFF2C5364],
  'فجر': [0xFF355C7D, 0xFF6C5B7B, 0xFFC06C84],
  'ربيع': [0xFF56AB2F, 0xFFA8E063],
  'سماء': [0xFF0F52D9, 0xFF64B5F6, 0xFFFFFFFF],
  'قرمزي': [0xFF42000A, 0xFFC0392B],
  'قوس': [0xFFE91E63, 0xFFFFC107, 0xFF00BCD4],
  'محيط': [0xFF000046, 0xFF1CB5E0],
  'خوخي': [0xFFED4264, 0xFFFFEDBC],
  'ليموني': [0xFFF7971E, 0xFFFFD200],
  'عنابي': [0xFF3D0010, 0xFFB0435A],
  'نعناع': [0xFF00B09B, 0xFF96C93D],
  'أرجواني': [0xFF41295A, 0xFF2F0743],
  'نحاس': [0xFFB79891, 0xFF94716B],
  'العلم': [0xFFD21034, 0xFFFFFFFF, 0xFF007229],
};


const gradients = <List<int>>[
  [0xFF6C5CE7, 0xFF2D7FF9],
  [0xFFFF512F, 0xFFF09819],
  [0xFF11998E, 0xFF38EF7D],
  [0xFF0F2027, 0xFF2C5364],
  [0xFFEC008C, 0xFFFC6767],
  [0xFFBF953F, 0xFFFCF6BA],
  [0xFFFF9A9E, 0xFFFAD0C4],
  [0xFFA18CD1, 0xFFFBC2EB],
  [0xFF00C6FF, 0xFF0072FF],
  [0xFF232526, 0xFF414345],
  [0xFFF7971E, 0xFFFFD200],
  [0xFF7F00FF, 0xFFE100FF],
  [0xFF134E5E, 0xFF71B280],
  [0xFFED213A, 0xFF93291E],
  [0xFFFDFBFB, 0xFFEBEDEE],
  [0xFF0F0C29, 0xFF302B63, 0xFF24243E],
  [0xFFFC466B, 0xFF3F5EFB],
  [0xFF00B4DB, 0xFF83A4D4, 0xFFF5F7FA],
];

const patterns = <String, String>{
  'none': 'بدون',
  'paper': 'ورق جرائد',
  'dots': 'نقاط',
  'stripes': 'خطوط',
  'rays': 'أشعة إعلانية',
  'grid': 'مربعات',
  'waves': 'أمواج',
  'circles': 'دوائر',
  'confetti': 'قصاصات',
  'hex': 'خلايا',
  'corners': 'أقواس الأركان',
};

const shapes = <String, String>{
  'rect': 'مستطيل',
  'rounded': 'مستطيل دائري',
  'circle': 'دائرة',
  'triangle': 'مثلث',
  'diamond': 'معين',
  'hexagon': 'سداسي',
  'star': 'نجمة',
  'heart': 'قلب',
  'arrow': 'سهم',
  'line': 'خط',
};

const frames = <String, String>{
  'rect': 'مستطيل',
  'rounded': 'دائري الحواف',
  'circle': 'دائري',
  'double': 'مزدوج',
  'gold': 'ذهبي',
};

const emojis = <String>[
  '😀','😂','😍','🥰','😎','🤩','🥳','🤔','👍','👏','🙏','💪','👌','🤝',
  '❤️','💙','💚','💛','💜','🔥','✨','⭐','🌟','💥','💯','✅','❌','❓',
  '🎉','🎊','🎁','🎂','🏆','🥇','📢','📣','📞','📱','💻','📷','🛒','🛍️',
  '💰','💵','🏷️','🚚','🏠','🏪','🏥','🏫','🕌','⛪','🌍','📍','⏰','📅',
  '🌹','🌴','🌙','☀️','☕','🍔','🍕','🍰','🥗','🚗','✈️','⚽','📚','🎓',
  '✏️','🖊️','💡','🔔','➡️','⬅️','⬆️','⬇️','🇸🇩',
];
