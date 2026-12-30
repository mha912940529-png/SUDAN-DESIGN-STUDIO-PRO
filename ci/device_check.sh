#!/bin/bash
# يثبت التطبيق ويشغله: أول تشغيل، إعادة فتح مع تخطي، ثم العودة من الخلفية
set -u
PKG=com.sudandesign.sudan_design_studio
mkdir -p device
fail() { echo "::error title=Device::$1"; adb logcat -d > device/logcat.txt; exit 1; }
shot() { adb exec-out screencap -p > "device/$1.png"; }
alive() { [ -n "$(adb shell pidof $PKG | tr -d '\r')" ] || fail "التطبيق توقف: $1"; }

adb install -r "$1" || fail "تعذر التثبيت"
adb logcat -c

adb shell screenrecord --time-limit 25 --size 540x1170 /sdcard/first.mp4 &
RECORD=$!
sleep 1
adb shell am start -W -n $PKG/.MainActivity | tee device/first_start.txt
shot 1-start
sleep 3; shot 2-middle
sleep 3; shot 3-late
sleep 12; shot 4-home
alive "أول تشغيل"
wait $RECORD
adb pull /sdcard/first.mp4 device/first.mp4

# البنر المتحرك: ثلاث لقطات بفارق مشهد، ثم تسجيل، ثم ضغط يفتح القسم
sleep 3; shot banner-a
sleep 4; shot banner-b
sleep 4; shot banner-c
adb shell screenrecord --time-limit 14 --size 540x1170 /sdcard/banner.mp4
adb pull /sdcard/banner.mp4 device/banner.mp4
adb shell input swipe 250 420 900 420 200
sleep 2; shot banner-swiped
adb shell input tap 540 420
sleep 2; shot banner-opened
adb shell input keyevent KEYCODE_BACK
sleep 2; shot banner-back
alive "البنر"

# قسم الصحف ثم مكتبة القصاصات ثم إضافة قصاصة في المحرر
adb shell input tap 960 1365
sleep 3; shot clip-1-hub
adb shell input tap 540 800
sleep 3; shot clip-2-library
adb shell input tap 800 650
sleep 2; shot clip-3-choice
adb shell input tap 540 2120
sleep 5; shot clip-4-editor
alive "القصاصات"

# يضغط العنصر الذي يحمل النص المطلوب
tap_text() {
  adb shell uiautomator dump /sdcard/u.xml >/dev/null 2>&1
  adb pull /sdcard/u.xml device/u.xml >/dev/null 2>&1
  xy=$(python3 - "$1" <<'PY'
import re, sys, xml.etree.ElementTree as ET
for n in ET.parse('device/u.xml').iter('node'):
    words = (n.get('content-desc', '') + '\n' + n.get('text', '')).split('\n')
    if sys.argv[1] in words:
        a, b, c, d = map(int, re.findall(r'\d+', n.get('bounds')))
        print((a + c) // 2, (b + d) // 2)
        break
PY
)
  [ -n "$xy" ] || { echo "::warning title=Device::لم يوجد: $1"; return 1; }
  echo "tap $1 at $xy" >> device/taps.txt
  cp device/u.xml "device/u-$(wc -l < device/taps.txt).xml"
  adb shell input tap $xy
  sleep 2
}

# أدوات العنصر الجديدة
tap_text 'الشفافية'; shot dock-1-opacity
# تشخيص: لمس مباشر لزر المنظور في صف الأدوات
adb shell input tap 504 2140; sleep 2; shot dock-1b-row-tap
tap_text 'المنظور'; shot dock-2-perspective
tap_text 'الموضع'; shot dock-3-position
tap_text 'الحدود'; shot dock-4-stroke
tap_text 'تلوين'; shot dock-5-color
tap_text 'القص'; shot dock-6-cut
tap_text 'القص'
# المجسم والظل
tap_text 'المنظور'; tap_text '3D مجسم'; tap_text 'طائر'; shot dock-7-solid
tap_text 'الظل'; shot dock-8-shade
tap_text 'المنظور'
# الأقنعة: شكل جاهز ثم تعديل نقاطه
tap_text 'القناع'; tap_text 'نافذة مقوسة'; shot mask-1-arch
tap_text 'النقاط'; shot mask-2-nodes
tap_text 'الأشكال'; tap_text 'عضوية'; tap_text 'قطرة'; shot mask-3-drop
tap_text 'بدون'; tap_text 'القناع'
# الطبقات في آخر الشريط: يسحب الشريط ثم يضغطها
tap_text 'الشفافية'; tap_text 'الشفافية'
adb shell uiautomator dump /sdcard/u.xml >/dev/null 2>&1
adb pull /sdcard/u.xml device/u.xml >/dev/null 2>&1
row=$(python3 - <<'PY'
import re, xml.etree.ElementTree as ET
for n in ET.parse('device/u.xml').iter('node'):
    if 'الموضع' in (n.get('content-desc', '') + '\n' + n.get('text', '')).split('\n'):
        a, b, c, d = map(int, re.findall(r'\d+', n.get('bounds')))
        print((b + d) // 2)
        break
PY
)
[ -n "$row" ] && adb shell input swipe 150 $row 950 $row 300 && sleep 2
tap_text 'الطبقات'; shot dock-9-layers
tap_text 'إغلاق'
alive "أدوات العنصر"

# التصدير: الشاشة ثم WEBP وJPG بالمشاركة (يختبر الترميز على أندرويد)
for format in WEBP JPG TIFF; do
  tap_text 'تصدير'; shot export-$format-1
  tap_text "$format"
  tap_text 'مشاركة'
  sleep 6; shot export-$format-2
  adb shell input keyevent KEYCODE_BACK
  sleep 2
  alive "تصدير $format"
done

# محرر القصاصة: نقرتان على القصاصة ثم الأقسام وفروعها وزر الرجوع
adb shell "input tap 530 460 & sleep 0.1; input tap 530 460"
sleep 3; shot clip-5-editor-sections
adb shell input tap 248 1324
sleep 1; shot clip-6-accent
adb shell input tap 832 1430
sleep 1; shot clip-7-colors
adb shell input keyevent KEYCODE_BACK
sleep 1
adb shell input keyevent KEYCODE_BACK
sleep 1
adb shell input tap 540 1324
sleep 2; shot clip-8-fonts
adb shell input keyevent KEYCODE_BACK
sleep 1
adb shell input tap 832 1500
sleep 1; shot clip-9-paper
alive "محرر القصاصة"

adb shell am force-stop $PKG
adb shell am start -W -n $PKG/.MainActivity
sleep 2; shot 5-second-intro
adb shell input tap 540 1100
sleep 4; shot 6-after-skip
alive "التخطي"

adb shell input keyevent KEYCODE_HOME
sleep 2
adb shell am start -W -n $PKG/.MainActivity
sleep 3; shot 7-resumed
alive "العودة من الخلفية"

# الستوري: المقاسات ثم المحرر ثم برواز بمقابضه ثم لوحة الظل
adb shell input tap 900 915
sleep 3; shot story-1-sizes
adb shell input tap 890 1350
sleep 4; shot story-2-editor
adb shell input tap 117 2100
sleep 2; shot story-3-frames
adb shell input tap 930 1650
sleep 3; shot story-4-handles
adb shell input tap 180 1950
sleep 1; shot story-5-element-tools
adb shell input tap 370 2100
sleep 2; shot story-6-shadow
alive "الستوري"

adb logcat -d > device/logcat.txt
if grep -E "FATAL EXCEPTION|E/flutter|Fatal signal" device/logcat.txt > device/errors.txt; then
  head -20 device/errors.txt
  fail "أخطاء في السجل"
fi
grep -E "Intro sound failed|AudioTrack|MediaPlayer" device/logcat.txt | head -20 > device/sound.txt || true
echo "::notice title=Device::$(grep -E 'TotalTime' device/first_start.txt) | sound errors: $(grep -c 'Intro sound failed' device/logcat.txt)"
