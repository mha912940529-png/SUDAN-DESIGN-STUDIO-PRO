class CanvasSize {
  const CanvasSize(this.name, this.w, this.h);
  final String name;
  final double w;
  final double h;
}

const a4 = CanvasSize('A4', 600, 850);
const square = CanvasSize('مربع', 600, 600);
const story = CanvasSize('ستوري', 450, 800);

const palette = <int>[
  0xFF000000, 0xFFFFFFFF, 0xFF7F8C8D, 0xFFE74C3C, 0xFFC0392B,
  0xFFE67E22, 0xFFF1C40F, 0xFFD4AF37, 0xFF2ECC71, 0xFF007A3D,
  0xFF1ABC9C, 0xFF3498DB, 0xFF2D7FF9, 0xFF1F3A93, 0xFF9B59B6,
  0xFF6C5CE7, 0xFFE91E63, 0xFF795548, 0xFFF5F0E1, 0xFF0E1116,
];

const gradients = <List<int>>[
  [0xFF6C5CE7, 0xFF2D7FF9],
  [0xFFFF512F, 0xFFF09819],
  [0xFF11998E, 0xFF38EF7D],
  [0xFF0F2027, 0xFF2C5364],
  [0xFFEC008C, 0xFFFC6767],
  [0xFFBF953F, 0xFFFCF6BA],
];

const patterns = <String, String>{
  'none': 'بدون',
  'paper': 'ورق جرائد',
  'dots': 'نقاط',
  'stripes': 'خطوط',
  'rays': 'أشعة إعلانية',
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
