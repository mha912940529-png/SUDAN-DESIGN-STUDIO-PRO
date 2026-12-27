# يولّد صوت الافتتاحية (أصوات مركبة بالكامل، بلا ملفات من الخارج)
import math
import random
import struct
import wave

RATE = 22050
LENGTH = 6.8
random.seed(7)
out = [0.0] * int(RATE * LENGTH)


def add(start, seconds, sample, gain):
    first = int(start * RATE)
    for i in range(int(seconds * RATE)):
        if first + i < len(out):
            out[first + i] += sample(i / RATE, i / (seconds * RATE)) * gain


def noise(smooth_from, smooth_to, shape):
    state = [0.0]

    def sample(t, x):
        a = smooth_from + (smooth_to - smooth_from) * x
        state[0] += a * (random.uniform(-1, 1) - state[0])
        return state[0] * shape(x)
    return sample


def tone(freq, decay):
    return lambda t, x: math.sin(2 * math.pi * freq * t) * math.exp(-decay * t) * min(1, t * 200)


swell = lambda x: math.sin(math.pi * x) ** 2
# تساقط الكروت
for start in (0.05, 4.9):
    for k in range(9):
        add(start + k * 0.085 + random.uniform(0, 0.03), 0.05,
            noise(0.8, 0.5, lambda x: (1 - x) ** 3), 0.2)
# ظهور الجريدة
add(0.05, 1.0, noise(0.02, 0.12, swell), 0.9)
add(0.05, 1.0, tone(70, 2.0), 0.25)
# صوت الورق عند الفتح
for k in range(14):
    add(0.72 + k * 0.045 + random.uniform(0, 0.02), 0.07,
        noise(0.7, 0.4, lambda x: (1 - x) ** 2), 0.16 + 0.1 * math.sin(math.pi * k / 13))
# دخول الكرت ودورانه
add(1.55, 0.6, noise(0.05, 0.25, swell), 0.55)
add(2.25, 0.65, noise(0.25, 0.04, swell), 0.6)
# تحديد الشخصية ثم القص
for k in range(11):
    add(3.35 + k * 0.085, 0.03, tone(1900 + k * 40, 120), 0.12)
add(4.33, 0.05, noise(0.9, 0.9, lambda x: (1 - x) ** 3), 0.5)
add(4.42, 0.05, noise(0.9, 0.9, lambda x: (1 - x) ** 3), 0.35)
add(4.55, 0.5, tone(880, 7), 0.18)
add(4.66, 0.6, tone(1318.5, 7), 0.16)
# نغمة الشعار
for i, f in enumerate((261.6, 392.0, 523.25, 659.25, 1046.5)):
    add(5.55 + i * 0.07, 1.2, tone(f, 2.6), 0.14 if f < 1000 else 0.06)

peak = max(abs(v) for v in out)
with wave.open('assets/sounds/intro.wav', 'wb') as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(RATE)
    fade = int(RATE * 0.15)
    frames = bytearray()
    for i, v in enumerate(out):
        v = v / peak * 0.7 * min(1.0, (len(out) - i) / fade)
        frames += struct.pack('<h', int(v * 32767))
    w.writeframes(bytes(frames))
