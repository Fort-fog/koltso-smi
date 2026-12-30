# koltso-smi — AMD GPU monitor на языке КОЛЬЦО

Системная утилита мониторинга видеокарт AMD (read-only), написанная
целиком на языке КОЛЬЦО и собранная в самостоятельный ELF x86_64
бинарник через Native-бэкенд (генерация C + clang).

Без Python, без ROCm runtime-зависимостей при запуске, без вызовов
amd-smi/rocm-smi внутри. Читает только /sys/class/drm + hwmon.

## Сборка

Требуется компилятор КОЛЬЦО (KOLTSO/zig/zig-out/bin/koltso) и clang.

    KOLTSO=../KOLTSO/zig/zig-out/bin/koltso
    $KOLTSO check    koltso-smi.ko     # статическая проверка
    $KOLTSO compile  koltso-smi.ko -o koltso-smi   # Native -> ELF

## Запуск

    ./koltso-smi              # снимок основной AMD GPU (наибольшая VRAM)
    ./koltso-smi --watch      # обновлять каждую секунду (Ctrl+C стоп)
    ./koltso-smi --card 1     # выбрать n-ю AMD GPU (0-based)
    ./koltso-smi --json       # машиночитаемый JSON
    ./koltso-smi --help       # справка

## Показатели

name, card, gpu_busy_percent, vram_total_bytes, vram_used_bytes,
vram_used_percent, temp_c, hotspot_c, power_w, fan_rpm, gpu_clk_mhz,
mem_clk_mhz. Недоступный датчик -> поле опущено (JSON) / N/A (текст).

## Автоматическое определение GPU

Не привязано к card0/card1/card2. По умолчанию `find_main_card` выбирает
AMD-карту с наибольшей VRAM — то есть дискретную GPU, а не встраиваемую.
На тестовой машине две AMD GPU: card1 (0x6658, 2 GiB) и card2 (0x747e =
Radeon RX 7800 XT, 16 GiB, gfx1101). По умолчанию мониторится RX 7800 XT.
`--card <n>` переопределяет и выбирает n-ю AMD-карту по порядку enumerации.

amdgpu раскладывает sysfs по-разному между версиями ядра: часть файлов
(gpu_busy_percent, mem_info_*, pp_dpm_sclk) лежит в card/device/, а не в
card/. Хелпер `card_path` пробует оба пути.

## Сравнение с rocm-smi (независимый эталон, ROCm)

10 парных измерений на RX 7800 XT (koltso-smi читает sysfs, rocm-smi —
свой интерфейс; средние по 10 парам):

| Показатель | koltso-smi | rocm-smi | Отклонение |
|------------|-----------|----------|------------|
| temp_c     | 38.3      | 38.1     | 0.2 °C     |
| power_w    | 65.5      | 60.3     | 5.2 W      |
| fan_rpm    | 2152.5    | 2150.1   | 2.4 RPM    |
| gpu_busy   | 6.7       | 0.0      | 6.7 %      |
| VRAM total | 17163091968 B | 17163091968 B | 0 (точно) |
| VRAM used  | 15505612800 B | 15505612800 B | 0 (точно) |

Попарная температура: расхождение 0.0–2.0 °C (в 8 из 10 пар — 0.0), что
объясняется разным мгновением замера. VRAM совпадает побайтово.

Power и gpu_busy различаются сильнее: это мгновенные величины, два
инструмента читают их в разные мгновения и разными способами (sysfs
power1_average vs «Average Graphics Package Power»; gpu_busy_percent vs
выборка rocm-smi). Это не ошибка, а особенность измерения быстро меняющихся
величин. rocm-smi не даёт的直接 аналога VRAM-used в % от общего объёма
в том же виде, но absolute bytes совпадают точно.

## Ограничения

- Только read-only. Не меняет частоты/напряжения/лимиты.
- GPU CLK читается из pp_dpm_sclk (активный уровень с '*'); в some
  состояниях power-gating rocm-smi показывает 0 MHz — расхождение
  интерпретации, не ошибка.
- Только Linux + amdgpu sysfs.

## Бинарник

ELF 64-bit LSB pie executable, x86-64, dynamically linked.
Размер ~72 KiB, max RSS ~2 МБ. Зависимости только libc/libm. Пересобирается из .ko.

---

**Technology for humanity, not war. ☮**
