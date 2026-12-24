import 'newspaper_model.dart';

// ربط مربعات النص: المربعات المرتبطة تحمل نصاً واحداً يتدفق من الأول للأخير
// ولو كانت على صفحات مختلفة. كل مربع يخزن حصته فقط في text.

typedef Fits = int Function(Json e, List<dynamic> items);

// أعضاء السلسلة بترتيبهم، مع عناصر صفحة كل منهم
List<(Json, List<dynamic>)> chainOf(NewsDoc doc, Object id) => [
      for (final page in doc.pages.cast<List<dynamic>>())
        for (final e in page.cast<Json>())
          if (e['chain'] == id) (e, page),
    ]..sort((a, b) =>
        (a.$1['chainIndex'] as int).compareTo(b.$1['chainIndex'] as int));

String _join(List<Json> members) {
  final out = StringBuffer();
  var separator = '';
  for (final e in members) {
    final text = e['text'] as String;
    if (text.isEmpty) continue;
    if (out.isNotEmpty) out.write(separator.isEmpty ? ' ' : separator);
    out.write(text);
    separator = e['chainSep'] as String? ?? '';
  }
  return out.toString();
}

// يعيد توزيع كل السلاسل، ويرجع true إن تغير شيء
bool reflowChains(NewsDoc doc, Fits fits) {
  final ids = <Object>{
    for (final page in doc.pages.cast<List<dynamic>>())
      for (final e in page.cast<Json>())
        if (e['chain'] != null) e['chain'] as Object,
  };
  var changed = false;
  for (final id in ids) {
    final chain = chainOf(doc, id);
    var rest = _join([for (final m in chain) m.$1]);
    for (var i = 0; i < chain.length; i++) {
      final (e, items) = chain[i];
      final before = e['text'];
      var head = rest;
      var separator = '';
      if (i < chain.length - 1) {
        e['text'] = rest;
        final (first, tail) =
            splitAfter(rest, rest.isEmpty ? 0 : fits(e, items));
        head = first;
        if (tail.isNotEmpty) {
          separator = rest.substring(first.length, rest.length - tail.length);
        }
        rest = tail;
      } else {
        rest = '';
      }
      e['text'] = head;
      e['chainSep'] = separator;
      if (head != before) changed = true;
    }
  }
  return changed;
}

// يجعل next تكملة لـ from
void linkBoxes(NewsDoc doc, Json from, Json next) {
  if (identical(from, next)) return;
  final id =
      from['chain'] ?? 'c${DateTime.now().microsecondsSinceEpoch}';
  from['chain'] = id;
  from['chainIndex'] ??= 0;
  unlinkBox(doc, next);
  final members = chainOf(doc, id as Object);
  final at = members.indexWhere((m) => identical(m.$1, from));
  next['chain'] = id;
  for (var i = at + 1; i < members.length; i++) {
    members[i].$1['chainIndex'] = i + 1;
  }
  next['chainIndex'] = at + 1;
}

// يخرج المربع من سلسلته ويبقى نصه فيه
void unlinkBox(NewsDoc doc, Json e) {
  final id = e['chain'] as Object?;
  if (id == null) return;
  e
    ..remove('chain')
    ..remove('chainIndex')
    ..remove('chainSep');
  final rest = chainOf(doc, id);
  for (var i = 0; i < rest.length; i++) {
    rest[i].$1['chainIndex'] = i;
  }
  if (rest.length == 1) {
    rest.first.$1
      ..remove('chain')
      ..remove('chainIndex')
      ..remove('chainSep');
  }
}

// قبل حذف مربع من سلسلة ينتقل نصه لجاره حتى لا يضيع
void releaseBeforeDelete(NewsDoc doc, Json e) {
  final id = e['chain'] as Object?;
  if (id == null) return;
  final members = [for (final m in chainOf(doc, id)) m.$1];
  final at = members.indexWhere((m) => identical(m, e));
  final text = e['text'] as String;
  if (members.length > 1 && text.isNotEmpty) {
    final next = at + 1 < members.length;
    final other = members[next ? at + 1 : at - 1];
    other['text'] = (next ? [text, other['text']] : [other['text'], text])
        .where((t) => (t as String).isNotEmpty)
        .join(e['chainSep'] == '\n' ? '\n' : ' ');
  }
  unlinkBox(doc, e);
}
