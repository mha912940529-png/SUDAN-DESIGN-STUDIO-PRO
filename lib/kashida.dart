// الكشيدة: مد الحرف المتصل لملء السطر بدل توسيع المسافات بين الكلمات

const tatweel = 'ـ';

// حروف تتصل بما بعدها
const _dual = 'بتثجحخسشصضطظعغفقكلمنهيئـ';
// حروف تتصل بما قبلها
const _joins = 'آأؤإئابةتثجحخدذرزسشصضطظعغـفقكلمنهوىي';
final _marks = RegExp('[\u064B-\u065F\u0670]');

// الموضع الذي تضاف فيه الكشيدة، أو -1 إن لم تقبل الكلمة المد
int kashidaSpot(String word) {
  // من آخر الكلمة، فالمد قرب النهاية أجمل
  for (var i = word.length - 1; i > 0; i--) {
    final next = word[i];
    if (!_joins.contains(next)) continue;
    var p = i - 1;
    while (p >= 0 && _marks.hasMatch(word[p])) {
      p--;
    }
    if (p < 0 || !_dual.contains(word[p])) continue;
    // لام ألف حرف واحد لا يقطع
    if (word[p] == 'ل' && 'اأإآ'.contains(next)) continue;
    return i;
  }
  return -1;
}

String stretchWord(String word, int count) {
  final at = kashidaSpot(word);
  if (at < 0 || count <= 0) return word;
  return word.substring(0, at) + tatweel * count + word.substring(at);
}
