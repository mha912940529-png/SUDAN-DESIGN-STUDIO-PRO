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
