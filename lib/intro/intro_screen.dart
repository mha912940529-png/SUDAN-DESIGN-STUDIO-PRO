import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../settings/store.dart';
import 'art.dart';
import 'sound.dart';

// وضع عنصر على المسرح في لحظة معينة
class Pose {
  const Pose(this.x, this.y,
      {this.scale = 1, this.tilt = 0, this.turn = 0, this.show = 1});
  final double x, y, scale, tilt, turn, show;

  static double _mix(double a, double b, double t) => a + (b - a) * t;

  static Pose at(List<(int, Pose)> keys, double ms) {
    if (ms <= keys.first.$1) return keys.first.$2;
    for (var i = 1; i < keys.length; i++) {
      final (end, b) = keys[i];
      if (ms > end) continue;
      final (start, a) = keys[i - 1];
      final t =
          Curves.easeInOutCubic.transform((ms - start) / (end - start));
      return Pose(_mix(a.x, b.x, t), _mix(a.y, b.y, t),
          scale: _mix(a.scale, b.scale, t),
          tilt: _mix(a.tilt, b.tilt, t),
          turn: _mix(a.turn, b.turn, t),
          show: _mix(a.show, b.show, t));
    }
    return keys.last.$2;
  }
}

const stageSize = Size(360, 640);
const introLength = Duration(milliseconds: 6800);

const _accents = [introBlue, introPink, introGold, introPurple];

const introCaptions = <(int, int, String)>[
  (350, 1500, 'اصنع الخبر بصورة مختلفة'),
  (1750, 3000, 'هويتك تبدأ من تصميمك'),
  (3250, 5000, 'قصّ، ابتكر، وأطلق إبداعك'),
  (5550, 99999, 'استوديو الإبداع\nمساحتك لصناعة أفكارك'),
];

const _paperPath = <(int, Pose)>[
  (0, Pose(180, 300, scale: 0.12, turn: -1.1, tilt: 0.5, show: 0)),
  (750, Pose(180, 290, scale: 1.05, turn: -0.25, tilt: 0.12)),
  (1500, Pose(180, 290, scale: 1.1, turn: 0, tilt: 0.06)),
  (2000, Pose(20, 250, scale: 0.55, turn: 0.9, tilt: 0.05, show: 0.22)),
  (5000, Pose(20, 250, scale: 0.55, turn: 0.9, tilt: 0.05, show: 0)),
  (5700, Pose(180, 135, scale: 0.62, turn: 0, tilt: 0.12)),
];

const _cardPath = <(int, Pose)>[
  (1500, Pose(430, 330, scale: 0.6, turn: -1.3, tilt: 0.2, show: 0)),
  (2000, Pose(180, 290, scale: 1.2, turn: -0.35, tilt: 0.1)),
  (2350, Pose(180, 290, scale: 1.22, turn: 0.12, tilt: 0.06)),
  (2900, Pose(180, 290, scale: 1.2, turn: pi + 0.12, tilt: 0.06)),
  (3300, Pose(-90, 330, scale: 0.6, turn: pi + 1.1, show: 0)),
  (5000, Pose(-90, 450, scale: 0.6, turn: 2 * pi + 0.9, show: 0)),
  (5750, Pose(95, 425, scale: 0.6, turn: 2 * pi + 0.18, tilt: -0.06)),
];

const _photoPath = <(int, Pose)>[
  (3000, Pose(180, 620, scale: 0.7, turn: 0.5, show: 0)),
  (3350, Pose(180, 290, scale: 1.05)),
  (4400, Pose(180, 290, scale: 1.05)),
  (4800, Pose(180, 282, scale: 1.14)),
  (5000, Pose(180, 282, scale: 1.14)),
  (5750, Pose(275, 425, scale: 0.52, turn: -0.18, tilt: -0.06)),
];

double _phase(double ms, double from, double to) =>
    ((ms - from) / (to - from)).clamp(0.0, 1.0);

// عدد أقل وحجم أكبر حتى تظهر الكروت بوضوح
final _behind = fallingCards(11, 11, small: 48, big: 78);
final _inFront = fallingCards(6, 4, small: 92, big: 128);

// الكروت كثيفة في البداية وعند التجميع، وهادئة خلف المشاهد
double _rain(double ms) =>
    0.95 - 0.6 * _phase(ms, 900, 1500) + 0.3 * _phase(ms, 4900, 5300);

// دفعة أمامية قصيرة في البداية وقبل التجميع
double _burst(double ms) => max(
    1 - _phase(ms, 650, 1000),
    min(_phase(ms, 4850, 5000), 1 - _phase(ms, 5300, 5650)));

// مشهد الافتتاحية عند لحظة محددة
class IntroStage extends StatelessWidget {
  const IntroStage(this.ms, {super.key});
  final double ms;

  Widget _place(Pose p, Size size, Widget child) {
    if (p.show <= 0.01) return const SizedBox.shrink();
    return Positioned(
      left: p.x - size.width / 2,
      top: p.y - size.height / 2,
      width: size.width,
      height: size.height,
      child: Opacity(
        opacity: p.show.clamp(0.0, 1.0),
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..rotateX(p.tilt)
            ..rotateY(p.turn)
            ..scale(p.scale, p.scale, p.scale),
          child: child,
        ),
      ),
    );
  }

  Widget _paper() {
    // الغلاف يدور حول كعب الجريدة كاشفاً الصفحتين الداخليتين
    final open = Curves.easeInOut.transform(_phase(ms, 650, 1400));
    final angle = open * pi;
    final back = angle > pi / 2;
    final w = paperSize.width;
    return Transform.translate(
      // الجريدة المغلقة في المنتصف، وتتمركز من جديد بعد فتحها
      offset: Offset(w / 2 * (1 - open), 0),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Positioned(
              left: 0,
              top: 0,
              child: RepaintBoundary(child: NewsPage(PaperSide.insideLeft))),
          Positioned(
            left: 0,
            top: 0,
            child: Transform(
              alignment: Alignment.centerRight,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0014)
                ..rotateY(angle),
              child: back
                  // ظهر الغلاف هو الصفحة اليمنى
                  ? Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.rotationY(pi),
                      child: const RepaintBoundary(
                          child: NewsPage(PaperSide.insideRight)),
                    )
                  : const RepaintBoundary(child: NewsPage(PaperSide.cover)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(Pose p) {
    final front = cos(p.turn) >= 0;
    final face = RepaintBoundary(child: CardFace(front: front));
    return front
        ? face
        : Transform(
            alignment: Alignment.center,
            transform: Matrix4.rotationY(pi),
            child: face,
          );
  }

  Widget _photo() {
    final done = _phase(ms, 4450, 4950);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: CutoutPainter(
              ms < 5000 ? _phase(ms, 3400, 4300) : 0,
              Curves.easeInOut.transform(_phase(ms, 4300, 4650)),
              done >= 1 ? 0 : done,
            ),
          ),
        ),
        if (ms >= 4600)
          Positioned(
            top: -14,
            right: -14,
            child: Transform.scale(
              scale: Curves.easeOutBack.transform(_phase(ms, 4600, 4900)),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  textDirection: TextDirection.ltr,
                  children: [
                    const Icon(Icons.check_circle,
                        size: 18, color: Colors.black),
                    const SizedBox(width: 4),
                    Text('PNG',
                        style: introText(12, Colors.black, FontWeight.w900)),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final card = Pose.at(_cardPath, ms);
    final logo = Curves.easeOutBack.transform(_phase(ms, 5500, 6100));
    return SizedBox.fromSize(
      size: stageSize,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: BeamPainter(
                  _phase(ms, 80, 700), sin(ms / 1100).toDouble()),
            ),
          ),
          Positioned.fill(
            child: CustomPaint(
              painter: FallingCardsPainter(_behind, ms, _rain(ms)),
            ),
          ),
          _place(Pose.at(_paperPath, ms),
              Size(paperSize.width * 2, paperSize.height), _paper()),
          _place(card, cardSize, _card(card)),
          _place(Pose.at(_photoPath, ms), photoSize, _photo()),
          if (logo > 0)
            Positioned(
              left: stageSize.width / 2 - 38,
              top: 252,
              child: Opacity(
                opacity: _phase(ms, 5500, 5800),
                child: Transform.scale(
                    scale: logo, child: const StudioMark(size: 76)),
              ),
            ),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: FallingCardsPainter(_inFront, ms, _burst(ms)),
              ),
            ),
          ),
          for (final (from, to, text) in introCaptions)
            if (ms >= from && ms < to)
              Positioned(
                left: 16,
                right: 16,
                top: 510,
                child: Opacity(
                  opacity: min(
                      _phase(ms, from.toDouble(), from + 300.0),
                      1 - _phase(ms, to - 220.0, to.toDouble())),
                  child: Transform.translate(
                    offset: Offset(
                        0, 14 * (1 - _phase(ms, from.toDouble(), from + 400.0))),
                    child: Column(
                      children: [
                        Text(text,
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.rtl,
                            style: introText(
                                    text.contains('\n') ? 21 : 23,
                                    Colors.white,
                                    FontWeight.w800)
                                .copyWith(shadows: const [
                              Shadow(color: Colors.black, blurRadius: 8)
                            ])),
                        const SizedBox(height: 8),
                        Container(
                          width: 70,
                          height: 4,
                          decoration: BoxDecoration(
                            color: _accents[introCaptions
                                .indexWhere((c) => c.$3 == text)],
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key, required this.next, this.sound});
  // الواجهة التي ننتقل إليها
  final Widget Function() next;
  final IntroSound? sound;

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _play =
      AnimationController(vsync: this, duration: introLength);
  // أكبر قفزة بين إطارين: الجهاز البطيء يبطئ الحركة ولا يتخطى المشاهد
  static const _step = Duration(milliseconds: 60);
  Ticker? _ticker;
  Duration _last = Duration.zero;
  bool _sounding = false;
  late final IntroSound _sound = widget.sound ?? IntroSound();
  Timer? _timer;
  bool _still = false;
  bool _started = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // تقليل الحركة في الجهاز: صورة ثابتة قصيرة بدل المشاهد
    _still = MediaQuery.disableAnimationsOf(context);
    if (_still) {
      _timer = Timer(const Duration(milliseconds: 1200), _finish);
    } else {
      _ticker = createTicker(_tick)..start();
      // ضمان ألا تبقى شاشة سوداء معلقة مهما حدث
      _timer = Timer(introLength * 3, _finish);
    }
  }

  void _tick(Duration elapsed) {
    var delta = elapsed - _last;
    _last = elapsed;
    if (delta > _step) delta = _step;
    // الصوت يبدأ مع أول حركة مرسومة لا قبلها
    if (!_sounding && delta > Duration.zero) {
      _sounding = true;
      if (AppSettings.instance.introSound) _sound.play(Duration.zero);
    }
    _play.value += delta.inMicroseconds / introLength.inMicroseconds;
    if (_play.value >= 1) _finish();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _sound.stop();
  }

  void _finish() {
    if (_done || !mounted) return;
    _done = true;
    _timer?.cancel();
    _ticker?.stop();
    _sound.stop();
    Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => widget.next()));
  }

  Future<void> _mute() async {
    final on = !AppSettings.instance.introSound;
    await AppSettings.instance.set('introSound', on);
    if (!mounted) return;
    setState(() {});
    if (on && !_still) {
      await _sound.play(introLength * _play.value);
    } else {
      await _sound.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _ticker?.dispose();
    _play.dispose();
    _sound.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final muted = !AppSettings.instance.introSound;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ColoredBox(
        color: introNight,
        child: MediaQuery.withNoTextScaling(
          child: IconTheme.merge(
            data: const IconThemeData(size: 24),
            child: Stack(
              fit: StackFit.expand,
              children: [
                GestureDetector(
                  key: const ValueKey('intro-skip'),
                  behavior: HitTestBehavior.opaque,
                  onTap: _finish,
                  child: SafeArea(
                    child: Center(
                      child: FittedBox(
                        child: Directionality(
                          textDirection: TextDirection.ltr,
                          child: AnimatedBuilder(
                            animation: _play,
                            builder: (context, _) => IntroStage(_still
                                ? introLength.inMilliseconds.toDouble()
                                : _play.value * introLength.inMilliseconds),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  child: Stack(
                    children: [
                      Positioned(
                        left: 8,
                        top: 4,
                        child: Material(
                          type: MaterialType.transparency,
                          child: IconButton(
                            key: const ValueKey('intro-mute'),
                            tooltip: muted ? 'تشغيل الصوت' : 'كتم الصوت',
                            color: Colors.white70,
                            icon: Icon(muted
                                ? Icons.volume_off_outlined
                                : Icons.volume_up_outlined),
                            onPressed: _mute,
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 12,
                        child: IgnorePointer(
                          child: Text('المس الشاشة للتخطي',
                              textAlign: TextAlign.center,
                              textDirection: TextDirection.rtl,
                              style: introText(11, Colors.white38)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
