import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/material.dart';

import '../intro/art.dart';
import 'art.dart';
import 'scenes.dart';

const showSceneTime = Duration(milliseconds: 4000);
const showSlideTime = Duration(milliseconds: 750);

// مقاس لوحة المشهد: يطابق مساحة البنر تحت شريط العنوان
const showSize = Size(941, 307);

// البنر المتحرك: تنقل تلقائي وبالسحب وبالمؤشرات، والضغط يفتح قسم المشهد
class HomeShowcase extends StatefulWidget {
  const HomeShowcase({super.key, required this.onOpen});
  final void Function(String section) onOpen;

  // تُوقفه الاختبارات التي تنتظر استقرار الشاشة
  static bool autoPlay = true;

  @override
  State<HomeShowcase> createState() => HomeShowcaseState();
}

class HomeShowcaseState extends State<HomeShowcase>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  // بداية بعيدة عن الصفر حتى يعمل التكرار في الاتجاهين
  static final _start = showScenes.length * 1000;
  final _pages = PageController(initialPage: _start);
  late final AnimationController _clock =
      AnimationController(vsync: this, duration: showSceneTime)
        ..addStatusListener(_finished);
  int _page = _start;
  int _fingers = 0;
  bool _awake = true;
  bool _calm = false;
  // الزمن الذي توقف عنده كل مشهد، حتى لا يقفز أثناء الانتقال
  final _frozen = <int, double>{};

  int get index => _page % showScenes.length;
  bool get playing => _clock.isAnimating;

  bool get _auto => HomeShowcase.autoPlay && !_calm;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _calm = MediaQuery.of(context).disableAnimations;
    _resume();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _awake = state == AppLifecycleState.resumed;
    _awake ? _resume() : _clock.stop();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock.dispose();
    _pages.dispose();
    super.dispose();
  }

  void _resume() {
    if (!_auto) {
      _clock.stop();
    } else if (_awake && _fingers == 0 && !_clock.isAnimating) {
      _clock.isCompleted ? _next() : _clock.forward();
    }
  }

  void _finished(AnimationStatus status) {
    if (status == AnimationStatus.completed && _fingers == 0) _next();
  }

  void _next() => _go(_page + 1);

  void _go(int page) {
    if (!_pages.hasClients) return;
    _pages.animateToPage(page,
        duration: showSlideTime, curve: Curves.easeInOutCubic);
  }

  void _changed(int page) {
    _frozen[_page] = _time(_page);
    _frozen.removeWhere((key, _) => (key - page).abs() > 1);
    setState(() => _page = page);
    _frozen.remove(page);
    _clock
      ..stop()
      ..value = 0;
    _resume();
  }

  PointerDownEvent? _down;

  void _hold(PointerDownEvent event) {
    _fingers++;
    _down = event;
    _clock.stop();
  }

  // اللمسة تُفحص هنا لأن القائمة تحجب الضغط عن محتواها أثناء الانتقال
  void _tap(PointerUpEvent event) {
    final down = _down;
    _release();
    if (down == null || down.pointer != event.pointer) return;
    _down = null;
    if ((event.position - down.position).distance > kTouchSlop ||
        event.timeStamp - down.timeStamp > const Duration(milliseconds: 400)) {
      return;
    }
    final page = (_pages.page ?? _page.toDouble()).round();
    widget.onOpen(showScenes[page % showScenes.length].section);
  }

  void _release() {
    if (_fingers > 0) _fingers--;
    _resume();
  }

  // بلا تشغيل تلقائي تظهر اللقطة المكتملة ثابتة
  double _time(int page) {
    if (!_auto) return 1800;
    if (page == _page) return _clock.value * showSceneTime.inMilliseconds;
    return _frozen[page] ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withNoTextScaling(
      child: RepaintBoundary(
        child: ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Listener(
                onPointerDown: _hold,
                onPointerUp: _tap,
                onPointerCancel: (_) => _release(),
                child: PageView.builder(
                  key: const ValueKey('showcase-pages'),
                  controller: _pages,
                  onPageChanged: _changed,
                  itemBuilder: _scene,
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _dots(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _scene(BuildContext context, int page) {
    final scene = showScenes[page % showScenes.length];
    return Semantics(
      key: ValueKey('showcase-${scene.id}'),
      button: true,
      label: scene.title,
      onTap: () => widget.onOpen(scene.section),
      child: AnimatedBuilder(
        animation: Listenable.merge([_clock, _pages]),
        builder: (context, _) {
          var away = 0.0;
          if (_pages.hasClients && _pages.position.hasContentDimensions) {
            away = ((_pages.page ?? _page.toDouble()) - page).clamp(-1.0, 1.0);
          }
          return ShowFrame(scene, _time(page), away: away);
        },
      ),
    );
  }

  Widget _dots() => LayoutBuilder(builder: (context, box) {
        final u = box.maxWidth / showSize.width;
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < showScenes.length; i++)
              GestureDetector(
                key: ValueKey('showcase-dot-$i'),
                behavior: HitTestBehavior.opaque,
                onTap: () => _go(_page + i - index),
                child: SizedBox(
                  width: 72 * u,
                  height: 62 * u,
                  child: Center(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: (i == index ? 42 : 15) * u,
                      height: 15 * u,
                      decoration: BoxDecoration(
                        color: i == index
                            ? showScenes[i].accent
                            : Colors.white54,
                        borderRadius: BorderRadius.circular(8 * u),
                        boxShadow: i == index
                            ? [
                                BoxShadow(
                                    color: showScenes[i].accent,
                                    blurRadius: 12 * u)
                              ]
                            : null,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      });
}

// لقطة واحدة من مشهد: away يعطي عمق الحركة أثناء الانتقال
class ShowFrame extends StatelessWidget {
  const ShowFrame(this.scene, this.ms, {super.key, this.away = 0});
  final ShowScene scene;
  final double ms, away;

  double _part(double from, double to) => Curves.easeOutCubic
      .transform(((ms - from) / (to - from)).clamp(0.0, 1.0));

  // دخول ثم خروج خفيف قبل المشهد التالي
  Widget _text(double delay, Widget child) {
    final enter = _part(delay, delay + 550);
    final leave = _part(3700, 4000);
    return Opacity(
      opacity: (enter * (1 - leave)).clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(60 * (1 - enter) + away * 90, -18 * leave),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // اقتراب هادئ للكاميرا خلال المشهد
    final zoom = 1 + 0.05 * (ms / 4000).clamp(0.0, 1.0);
    return FittedBox(
      fit: BoxFit.cover,
      child: SizedBox.fromSize(
        size: showSize,
        child: ClipRect(
          child: Stack(
            children: [
              Positioned.fill(
                  child: CustomPaint(painter: SceneLight(scene, ms))),
              Positioned(
                left: 0,
                top: 0,
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.001)
                    ..translate(away * 190.0)
                    ..rotateY(away * 0.6),
                  child: Transform.scale(
                      scale: zoom, child: SceneArt(scene, ms)),
                ),
              ),
              Positioned(
                right: 28,
                top: 14,
                bottom: 40,
                width: 368,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  textDirection: TextDirection.ltr,
                  children: [
                    _text(
                        200,
                        Text(scene.title,
                            key: ValueKey('title-${scene.id}'),
                            textAlign: TextAlign.right,
                            textDirection: TextDirection.rtl,
                            maxLines: 2,
                            style: introText(46, Colors.white, FontWeight.w900)
                                .copyWith(height: 1.25, shadows: const [
                              Shadow(color: Color(0x99000000), blurRadius: 12)
                            ]))),
                    const SizedBox(height: 4),
                    _text(
                        420,
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(scene.subtitle,
                              textDirection: TextDirection.rtl,
                              style: introText(
                                  27, scene.accent, FontWeight.w700)),
                        )),
                    const SizedBox(height: 14),
                    _text(
                        640,
                        Align(
                          alignment: Alignment.centerRight,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 26, vertical: 4),
                            decoration: BoxDecoration(
                              color: scene.accent,
                              borderRadius: BorderRadius.circular(30),
                              boxShadow: [
                                BoxShadow(color: scene.glow, blurRadius: 18)
                              ],
                            ),
                            child: Text(scene.action,
                                textDirection: TextDirection.rtl,
                                style: introText(24, const Color(0xFF14082E),
                                    FontWeight.w900)),
                          ),
                        )),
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
