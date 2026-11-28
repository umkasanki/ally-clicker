# AllyClicker — Контекст сессии

> Этот файл обновляется перед каждым коммитом.
> При старте новой сессии — прочитай этот файл первым.

---

## Hide from screenshots (2026-11-09) — released in v0.2.8

Settings > Behavior > Screenshots (moved from Effects on 2026-11-28): "Hide from screenshots and screen recordings"
(`appearance.hideFromCapture`, default on). The panel, the scroll anchor dot and the
click ripple get `sharingType = .none` (`PanelWindow.setHiddenFromCapture`), so every
capture shows what is under them while they stay on screen; the Settings window is
never hidden. Verified on the Mac with a real `screencapture`. AllyKeyboard got the same
setting the same day. Also: `build-app.sh` now asks `swift build --show-bin-path` for the
core module and library — Swift 6.4 defaults to the `swiftbuild` system, which lays out
`.build` differently, and the old fixed paths broke the build. 114 tests green; local
build installed in `/Applications`.

---

## Scroll Acceleration (2026-10-31) — released in v0.2.7

The user asked for a "dynamic" scroll intensity (static/dynamic mode, speed from the
vertical/horizontal ratio). Chosen instead: keep the mechanics, add **Acceleration**
(`autoScroll.accelerationExponent`, 0.5–2.0, default 0.5 = the original √ ramp). The ramp is
normalised at 40 px past the dead zone, so higher values are slower near the anchor and faster
far out. The ratio idea was dropped: it divides by ~0 when moving straight down, jitters, and
horizontal offset already scrolls sideways. 113 tests green.

---

## ✅ Resolved in v0.2.6 (2026-10-27/28) — late clicks

The previous chat grew too long (the Claude input field lagged) and was closed
by the user; work continued from here.

### Сессия 2026-10-28 (~00:25 PDT) — допуск вернули, разделили на два

- Замеры снова: load ~4, свободно 93 % памяти, своп 0, троттлинга нет;
  AllyClicker / SmartNav Lite / AllyKeyboard — 2–4 % ядра. SmartNav Lite 27.10
  менялся только в документации, скорости/Motion в его логе те же (14/13, 105);
  AllyKeyboard не менялся с 25.10. Мак был выключен 27.10 10:35 → 23:03.
- **Jitter tolerance поставлена 3** (была 1). Копия до правки:
  `settings.json.backup-2026-10-28`. Когда именно 5 → 2 — не установить (лога
  настроек и снимков Time Machine нет); 2 → 1 — между 10:07 и 10:21 27.10, во
  время отката/переустановки.
- Пользователь думал, что допуск касается только прокрутки — **нет**, это
  основной порог dwell-клика (`DwellEngine` — радиус вокруг точки остановки).
- **Допуск разделён на два** (коммит после `2c5f2cf`): `stillness.sensitivity`
  (Jitter tolerance) — клики, кнопки, drag; новый `autoScroll.stillRadiusPx`
  (Scroll jitter tolerance, 1–10, по умолчанию 3) — выход из прокрутки, где это
  сдвиг за кадр, т.е. скорость. Старый файл с разделом `autoScroll` без ключа
  берёт значение клика, так что после обновления ничего не меняется. 110 тестов
  зелёные; локальная сборка установлена в `/Applications`.
- **Защита ресурсов закоммичена** (`2c5f2cf`) и вошла в v0.2.6.
- Пользователь проверил — всё устраивает. Выпущен **v0.2.6**, установлен через Homebrew.

### Жалоба пользователя (27.10, день)

Сегодня клики AllyClicker срабатывают **позже, чем обычно**: dwell «подтормаживает».
Одновременно пользователь ощущал, что весь компьютер тормозит и клавиатура
«залипает» при печати. Подозрение пользователя — нехватка ресурсов: AllyClicker
маленький, его «поддавливают» тяжёлые приложения, а это его единственный способ
кликать. Просьба: защитить AllyClicker, чтобы у него всегда были ресурсы.

### Что уже выяснено (замеры 27.10 ~10:10 PDT)

- **Система не перегружена:** 10 ядер, простой 60–89 %, load ~3, свободно 80 %
  памяти из 32 ГБ, своп 0, перегрева/троттлинга нет. AllyClicker, SmartNav Lite,
  AllyKeyboard — по 0–2 % CPU. Заметные потребители: OrbStack Helper (16–43 %
  одного ядра, 3.3 ГБ), WindowServer (19–24 %, часть — от RustDesk), само
  приложение Claude (~43 % ядра, 3.3 ГБ).
- **«Залипание клавиатуры» — скорее всего не система**, а поле ввода Claude в
  очень длинном чате с десятками картинок (или задержка RustDesk, если печатать
  удалённо). Не проверено: пользователь не пробовал печатать в TextEdit.
- **Сильный кандидат на «поздние клики» — Jitter tolerance.** В `settings.json`
  `stillness.sensitivity`: 22.10 было **5**, утром 27.10 — **2**, сейчас — **1**.
  Чем меньше допуск, тем дольше dwell ждёт, пока дрожание хедтрекера уляжется:
  замер 13.09 (раздел ниже) — допуск 1 → медиана 0.71 с, допуск 3 → 0.43 с,
  хвост до 1–1.4 с. Пользователю сказано; вернул ли он 3–5 — **не известно,
  спросить первым делом.**
- **Изменения v0.2.4/v0.2.5 обычные клики не трогают** (сверено по коду): пауза
  `modeExitGrace` (0.5 с) и требование сдвига действуют только после выхода из
  режима-перехвата (прокрутка, перемещение панели). Но **клик сразу после
  прокрутки** намеренно позже: 0.5 с паузы + нужен сдвиг курсора. Если тормоз
  только там — уменьшать «Pause after scrolling».

### Хронология установок сегодня

1. Стоял v0.2.5 (Homebrew).
2. Пользователь пожаловался на «странные клики» → откатили установку на
   **v0.2.3** (релизный .dmg, sha256 сверен с cask). Код в репо не откатывали.
   Копия настроек 0.2.5: `~/Library/Application Support/AllyClicker/settings.backup-0.2.5.json`
   (отличается от текущих только тремя полями-дефолтами и sensitivity 2 vs 1).
3. Сделана защита ресурсов (ниже) и **установлена локальная сборка поверх 0.2.3**:
   сейчас в `/Applications` — `0.2.5 (1)` = код v0.2.5 + незакоммиченная защита.
   Homebrew считает, что стоит 0.2.5 из релиза.

### Защита ресурсов — сделано, установлено, закоммичено 28.10 (`2c5f2cf`)

Рабочая копия (`git status`): `main.swift`, `DwellRunner.swift`,
`AutoScroller.swift` изменены; новые `Sources/AllyClickerCore/TickClock.swift`
и `Tests/AllyClickerTests/TickClockTests.swift`. 106 тестов зелёные, сборка ок.

1. **App Nap отключён** (`macos/App/AllyClicker/main.swift`) — как в SmartNav Lite:
   `UserDefaults NSAppSleepDisabled = true` + `ProcessInfo.beginActivity(
   [.userInitiatedAllowingIdleSystemSleep, .latencyCritical])`, токен держится
   через `withExtendedLifetime` вокруг `app.run()`. Раньше AllyClicker (фоновый,
   без Dock-иконки) был ровно тем, что macOS усыпляет и чьи таймеры коалесцирует.
2. **I2 закрыт — время по часам, не по тикам.** `TickClock` (ядро): каждому тику
   засчитывается реально прошедшее время (`ProcessInfo.systemUptime`), шаг
   ограничен 0.1 с (после сна/паузы dwell не срабатывает мгновенно — курсор в
   этот промежуток никто не видел), часы назад → 0, `reset()`. Подключён в
   `DwellRunner` (сброс, пока режим-перехват держит курсор) и в `AutoScroller`
   (там был тот же дефект — фиксированные 0.016 с на кадр).
3. **Не сделано (п.3, по решению пользователя — только если 1–2 не хватит):**
   вынести 5-мс отсчёт и движок из главного потока на очередь `.userInteractive`
   (UI-эффекты — в main). Крайний вариант — real-time thread policy. Жёстко
   зарезервировать CPU обычному приложению macOS не позволяет (nice < 0 — root).

### Что делать дальше (по порядку)

1. Спросить пользователя: поменял ли Jitter tolerance обратно на 3–5, и как
   теперь клики — обычные и сразу после прокрутки.
2. Если хорошо — закоммитить защиту ресурсов (префикс `[ally-clicker]`, без
   атрибуции Claude), обновить этот раздел, выпустить **v0.2.6** (тег → CI →
   Homebrew), поставить через `brew upgrade --cask allyclicker`.
3. Если клики всё ещё поздние при допуске 3–5 — замерить (как 13.09: от конца
   наводки до клика) и смотреть п.3 (отсчёт вне главного потока).
4. Мелочь в WSL-копии (`ssh wsl`, `~/projects/ally-clicker`): отстаёт на 7
   коммитов, локальных правок нет — перед работой там `git pull`.

### Попутное (не AllyClicker)

- **SmartNav Lite** (`~/Projects/smartnav/SmartNavLite`, отдельный репо): утром
  27.10 ~07:5x он вышел штатно (в его логе «camera handed back»), и пользователь
  остался без управления. Пользователь считал, что это красная кнопка окна. По
  коду и по дизассемблированию установленного бинаря красная кнопка **только
  закрывает окно** (`applicationShouldTerminateAfterLastWindowClosed` → false);
  выход был командой выхода — вероятнее всего Quit в меню иконки Dock. Предложено
  подтверждение на любой выход (No слева / Yes справа, Return/Esc = No) —
  пользователь сказал «пока нет».

---

## Порт под Windows отменён — 2026-10-03

Приложения под Windows не будет; вопрос закрыт пользователем. Ветка
`feature/windows-app` удалена, её работа сохранена меткой `abandoned/windows-app`.
Подробности и способ достать — в шапке `windows-plan.md`.

Следствие для порядка в репозитории: **ветка теперь одна, `main`.** Прежнее
правило «работа над Windows идёт в feature/windows-app» отпало, а вместе с ним
и путаница, из-за которой маковские правки всё лето уходили в виндовую ветку.

---

## Статус проекта

**Current phase:** the macOS version works, release **v0.2.8** (Homebrew tap + .dmg),
installed for the user via Homebrew. One branch — `main`; the Windows port is cancelled.
**Last action:** hide from screenshots (`appearance.hideFromCapture`) and a build-script fix for Swift 6.4; release v0.2.8, installed via Homebrew.

### Релизы после v0.2.0

| Версия | Что вошло |
|---|---|
| v0.2.1 | CC0-звуки, README-витрина со скриншотами и GIF, подсказка Panel без «Apply», локальная сборка берёт версию из тега |
| v0.2.2 | DRAG шлёт события как настоящая мышь (HID-источник, clickState 1, дельты); установка вынесена в `docs/INSTALL.md` |
| v0.2.3 | Панель выше AllyKeyboard (`assistiveTechHighWindow + 2`) |
| v0.2.4 | Остановка прокрутки не кликает (`clickOnExit`, выкл.) + Pause after scrolling (`modeExitGraceMs`, 500 мс) |
| v0.2.5 | Scroll exit delay (`autoScroll.exitDelayMs`, 0–2 с, по умолчанию 0) |
| v0.2.6 | App Nap выкл. + время по часам (`TickClock`); Scroll jitter tolerance (`autoScroll.stillRadiusPx`) отдельно от Jitter tolerance кликов |
| v0.2.7 | Scroll Acceleration (`autoScroll.accelerationExponent`, 0.5–2.0, default 0.5 = original √ ramp) |

### ✅ Сессия 2026-10-27 — выход из прокрутки перестал быть ловушкой

**Жалоба 1 (v0.2.4):** остановил прокрутку — и открылась задача на дашборде. Выход из
прокрутки кликал, а `armDefaultIfEnabled` брал за «точку последнего клика» якорь
прокрутки: курсор в этот момент далеко от якоря (расстояние и есть скорость), так что
защита «нужен реальный сдвиг» снималась сразу. Теперь: клик при выходе по желанию
(`clickOnExit`, выкл.), точка — где курсор реально остановился, и после выхода идёт
`modeExitGrace` (500 мс), в течение которой ничего не срабатывает.

**Жалоба 2 (v0.2.5):** «зазевался — и прокрутка закончилась». Выход срабатывал через
тот же AutoMouse Delay (0.2 с), что и клик. Добавлена **Scroll exit delay** — добавка
к AutoMouse Delay, 0–2 с, по умолчанию 0 (поведение как раньше). Порог выхода в
`AutoScroller.step()`: `dwellSeconds + exitDelay`. Значения вне диапазона при чтении
настроек зажимаются. Проверено пользователем вживую.

**Известное ограничение, не исправлено:** неподвижность в `AutoScroller` считается
**от прошлого кадра** (сдвиг за 16 мс ≤ Jitter tolerance), а не от точки. При
sensitivity 5 это ~300 pt/с: медленное плавное движение тоже считается неподвижностью,
задержка лишь отодвигает выход. Если станет мешать — считать неподвижность от точки,
как в dwell-движке.

### 🔬 Сессия 2026-09-13, часть 2 — задержка автоклика: измерено, не угадано

**Жалоба:** «автоклик на маке срабатывает заметно позже, чем в Windows PNC, хотя интервал
там и там 0.2 с». Проверено наблюдателями (только чтение, ничего не внедряли).

**Настройки совпадают.** Реальный конфиг PNC 3.0.3.2 из реестра пользователя:
`dwellTimeMouseMs` 195, `sensitivity` 1, `trackerIntervalMs` 5. У нас — 200 / 1 / 5.
Калибровка выключена (`calibration.enabled: false`), значит `effectiveDwellMouseSeconds`
берёт ручное значение, ничем не переопределяется.

**Первая гипотеза оказалась неверной.** Я предположил пункт I2 — накопление номинального
`dt = 5 мс` вместо настоящего времени, из-за чего занятая главная очередь растягивает
ожидание. Замер опроверг: от последнего сброса якоря до клика — **0.198–0.208 с** на
одиннадцати кликах подряд. Таймер успевает, I2 в реальной нагрузке не проявляется
(остаётся латентным дефектом, но к этой жалобе отношения не имеет).

**Настоящая причина — не ожидание, а доползание курсора до неподвижности.** Разложение
каждого клика на «от конца наводки → до клика»:

| | доползание | ожидание | сбросов якоря | всего |
|---|---|---|---|---|
| допуск 1, Motion 59 | 0.16–1.42 с | 0.20 с | 5–8 (до 16) | медиана **0.708 с** |
| допуск 3, Motion 111 | — | — | — | медиана **0.430 с** |

Курсор после наводки не стоит: дрожит с амплитудой больше пикселя и обнуляет отсчёт по
5–8 раз. Ожидание в 0.2 с начинается только когда дрожание уложится в допуск.

**Что помогло:** поднять `stillness.sensitivity` с 1 до 3 (основной вклад) и Motion в
SmartNav Lite с 59 до 111 — то есть к виндовому значению пользователя. Минус 39% по
медиане. Для справки: у Windows время успокоения мерили ~235 мс плюс ожидание 195 мс =
0.430 с — ровно та медиана, что получилась на маке. Замеры делались по-разному, так что
это совпадение, а не доказательство паритета.

**Осталось:** хвост. Обычный клик 0.2–0.45 с, но изредка 0.9–1.3 с при 11–21 сбросе.
Следующий шаг, если помешает — допуск 4–5 и новый замер. Риск: чем больше допуск, тем
дальше курсор от цели в момент клика. Ответ на это есть у Дейва — `dwell.m` усредняет
позицию по 10 отсчётам за последние 60% ожидания (`AVERAGE_POS_SAMPLES`,
`AVERAGE_POS_DWELL_FRAC 0.6`) и кликает по средней точке. Брать это, а не возвращать допуск.

**Как считают время образцы** (все трое — по настоящим часам, мы единственные копим тики):
- DwellClick: таймер с абсолютным сроком, на движении дальше `dwellRadius` срок
  переставляется вперёд — `setFireDate: now + dwellTime` (`DCMouseTap.m`).
- Дейв: `dwellTimeout = GetCurrentEventTime() + dwellTimeInterval`, сдвигается при уходе
  дальше `dwellJitterDistance` (`dwell.m`).
- Спека PNC, наша же: «trackerIntervalMs is the tick cadence. **Pass the real dt.**»

### ✅ Сессия 2026-09-13 — слой надзора: не верить своей памяти о мире

Началось с жалобы: окно, которое тащишь функцией DRAG, двигается рывками, когда курсор
ведёт SmartNav Lite. Через RustDesk того же не происходило. Причина оказалась **не у нас**:
SmartNav слал движение как `mouseMoved` даже при зажатой кнопке, потому что в его контексте
события флаг «кнопка нажата» выставлялся один раз при старте и больше не менялся. Починено
там же; подтверждено измерением — наблюдатель на маке записал левую кнопку зажатой все 22
секунды перетаскивания.

Дальше нашли **общий принцип**, и он важнее самой правки: приложение не должно верить
собственной памяти о мире. Каждый тик (он уже есть, 5 мс) стоит заново спрашивать те
несколько фактов, от которых всё зависит, и чинить расхождение, а не рассуждать из него.
Три места, где это было нарушено — все три закрыты (`f93410a`, до него — правка DRAG):

1. **Зажатая кнопка.** Новый порт `ButtonStateReading` (адаптер —
   `CGEventSource.buttonState(.combinedSessionState, …)`, только чтение). Если мы считаем,
   что тащим, а кнопка не нажата — перетаскивание сдаётся. Плюс при старте отпускается
   кнопка, застрявшая от прошлого запуска: так делает и мак-эталон Дейва (`mouseReset()` →
   `SCRUT_ReleaseAllMouseButtons()`). Порт сразу умеет все три кнопки — задел под
   `rightDouble` / перетаскивание правой.
2. **Петля кликов.** Автоскролл и перемещение панели больше **не останавливают** runner.
   Он тикает всегда и на каждом тике спрашивает `isSuspended` — ответ выводится из самих
   режимов (`autoScroller.isActive`, `panel.isMoving`). Состояния «остановлена, а режима
   нет» больше не существует: раньше один несостоявшийся обратный вызов оставлял
   пользователя без кликов навсегда, а выйти из этого нельзя — выход требует клика.
3. **Универсальный доступ.** Проверялся один раз при запуске; если его отзывали, каждое
   событие молча выбрасывалось, а приложение считало, что кликнуло. Теперь право
   перечитывается (кэш на секунду), при потере активная функция снимается — панель это уже
   показывает, — и ничего не взводится, пока право не вернётся.

**Эталоны, по которым сверялись:** DwellClick (`pilotmoon/DwellClick`, Apache-2.0 — читали
как образец, код не переносили) и мак-SmartNav Дейва. У DwellClick взят ход «проверять
право в момент действия и выключать функцию, а не делать вид, что кликнули»
(`DCClickMachine.performEvent`, `NMUniversalAccessHelper`), и «спрашивать режим в момент
действия, а не глушить свой механизм» (`engine.override`).

**Сознательно НЕ взяли:** изменяющий перехватчик событий DwellClick (`DCMouseTap`), который
переписывает тип чужих событий движения в `leftMouseDragged`. Он поставил бы наш процесс в
путь ввода всей системы — против `spec.md §3.5` — и покупал бы совместимость, которая у нас
уже есть: SmartNav Lite теперь сам шлёт перетаскивание при любой зажатой кнопке, а трекер
Дейва делал это всегда.

81 тест зелёный (было 75). Проверено вживую на маке: обычные клики, автоскролл целиком
(зигзаг → остановка → клик выхода → клики вернулись), перемещение панели, перетаскивание окна.

### ✅ Закрыто (сессия 2026-07-14)
- **Звук на старте драга** (`c8eb48d`) — собрано, установлено, подтверждено на слух.
- **Стабильная подпись релизов** — секреты `SIGNING_P12_BASE64` / `SIGNING_P12_PASSWORD`
  залиты (экспорт `.p12` из `AllyClicker Self-Signed` сделан в GUI-Терминале Мака).
  Релиз **v0.1.3** выпущен; проверено: `.dmg` подписан `Authority=AllyClicker Self-Signed`
  (= локальным install.sh). Грант Универсального доступа теперь держится у всех сборок.
- Экспорт private key возможен только из GUI-сессии Мака (по SSH —
  «User interaction is not allowed»); keychain-пароль связки = `allyclicker`.

### ✅ Релиз v0.1.6 (2026-07-27) — модель «активной команды» доведена
Проверено вживую на Маке (включая сборку из новой структуры `macos/`):
- **Активная функция больше не слетает сама:** idle-disarm выключен по умолчанию
  (`idleDisarmSeconds = 0`). Пользователь: «автоматическое снятие левого клика больше
  добавляет проблем, чем решает». Настройка осталась, но по умолчанию off.
- **Left возвращается после ВСЕХ функций,** включая режимы-захваты: после выхода из
  авто-скролла и после перемещения панели (`DwellController.armDefaultIfEnabled()`).
  Раньше там не оставалось активной функции вообще — это был реальный пробел.
- **Дребезг кромки панели** больше не отменяет функцию: swipe-reset дебаунсится
  (`DwellEngine.swipeDebounce = 15 мс`); настоящий мазок отменяет мгновенно.
- 75 тестов зелёные. ⚠️ При апгрейде со старых версий в `settings.json` остаётся
  `idleDisarmSeconds: 120` — лечится Reset to defaults или вручную (у Олега уже 0).

### 🔀 Reorg в монорепо — СДЕЛАН (2026-07-27)
`App/ Sources/ Tests/ tools/ Package.swift` → **`macos/`** (через `git mv`, история цела).
Скрипты (`build-app.sh`/`install.sh`/`make-dmg.sh`) работали и так — они делают
`cd $(dirname $0)/..`, что теперь = `macos/`; обновлены только usage-комментарии.
Пути поправлены в `ci.yml` (`working-directory: macos`), `release.yml`
(`macos/App/Info.plist`, `./macos/App/make-dmg.sh`, `macos/build/*.dmg`), README.
**Проверено:** Linux CI зелёный (72 теста) с новой структурой.
**Проверено на Маке (2026-07-27):** `./macos/App/install.sh` собирает, подписывает
(стабильная identity) и ставит в `/Applications` из новой структуры; артефакты — в
`macos/build/`. release.yml тоже отработал (релиз v0.1.6). Старые `App/`+`build/` в корне
Мака удалены как остатки прежней структуры.
Мелочь закрыта: папка с опечаткой `counds/` → **`sounds/`** (в ней `tone1.WAV`, пока не используется).

### 🪟 Следующая большая веха: Windows-версия (план в docs/windows-plan.md)
**Решено: C#/.NET** (после спайка — см. ниже). Следующий шаг: W0 (каркас `windows/`) → W1 (порт движка + xUnit).
Решено (2026-07-26): **C#/.NET (WPF)**, монорепо с **полным reorg** (`macos/` + `windows/`),
спека — общий контракт. Главное требование — не зависать вместе с чужим софтом
(SendInput async + UIA с таймаутом). **Завтра начинаем с reorg репо**, затем W0→W8.
Подробности и шаги reorg — в `docs/windows-plan.md`.

### ⏳ Осталось (macOS)
- **Первый грант Универсального доступа** — выдать один раз вручную (тумблер;
  до гранта приложение не кликает — замкнутый круг; мышь/помощник/встроенный Dwell).
  После этого, благодаря стабильной подписи, грант больше не слетит.

### 🎯 Точка остановки (перерыв после релиза v0.1.1)

**Раздача настроена и работает:**
- Публичный репозиторий, релизы через тег `v*` → GitHub Actions (`release.yml`)
  собирает `.dmg`, публикует Release, обновляет cask в `umkasanki/homebrew-tap`
  (нужен секрет `TAP_TOKEN` — добавлен). Установка:
  `brew tap umkasanki/tap && brew trust umkasanki/tap && brew install --cask allyclicker`
  (+ `xattr -dr com.apple.quarantine …`, т.к. self-signed без нотаризации).
- Текущий релиз: **v0.1.6**. `macos/App/make-dmg.sh` — ручная сборка dmg.
- Codesign по SSH: чинится через `security set-key-partition-list … -k allyclicker`
  (ключ требовал интерактивного подтверждения → «errSecInternalComponent»).

**Правки размеров/единиц (v0.1.1):** ширина панели в **pt**, дефолт **50**, шаг **1**,
минимум **30**; размеры иконок кнопок и радиус скругления (**10% width**) —
пропорциональны ширине.

**Соседний проект `ally-keyboard`:** добавлена иконка (красная клавиатура, house-style)
+ `tools/`. Скилл `macos-app-icon` дополнен вариантом Xcode asset-catalog.

Сделано ранее в сессии (всё в git):
- **Настройки (3 вкладки):** Behavior (тайминги, поведение, Cursor precision,
  Sound, Startup/Launch-at-login), Panel (ориентация, редактор кнопок с тумблерами,
  стиль/размер иконок, ширина, прозрачность, Launch collapsed), About (иконка,
  версия, кредиты, ссылка). Футер: Reset / Cancel / **Save** (применяет + закрывает).
- **Редактор панели** (4.1.5) + live-пересборка (4.2.1); ON/OFF закреплена первой,
  но опциональна; KEYBOARD убрана (переедет на отдельную панель).
- **Ориентация** панели V/H (гориз. дефолт — сверху по центру).
- **Звук** (5.2): системные звуки на арм/клик, гейт `appearance.audio`. НЕ проверен на слух.
- **Автозапуск** (5.1): `SMAppService`, тумблер Launch at login — проверен.
- **Иконка v2** (`.icns`) + скилл `macos-app-icon` (в `~/.claude/skills` и в репо).
- **Установка** (5.4): `App/install.sh` → `/Applications`.

Осталось:
- 4.1.6 KEYBOARD-цель — отложено до отдельной панели клавиатуры.
- 5.3 финальный прогон всех функций вживую.
- Нотаризация — только для раздачи (нужен Apple Developer ID).
- Косметика: курсор при перетаскивании панели.
- Экран входа (loginwindow): наше приложение туда не может; использовать
  встроенные Dwell + Универсальную клавиатуру macOS.

### Проверено вживую (работает)
- LEFT / RIGHT / DOUBLE клики; DRAG (выделение/область)
- MIDDLE: auto-scroll (якорь, динамика, intensity=0.5) + умный клик по ссылке →
  новая вкладка (Safari/Firefox). Выход из скролла: **перестал водить курсором
  (замер на месте) → автоклик ЛКМ + выход** (как обычный dwell); либо мазок по панели
- Панель: сворачивание, перемещение головой (DRAG+ON/OFF), сохранение позиции,
  immune к desktop-reveal, зажим в экран, тёмная тема, скользящая плашка
- Стабильная подпись (грант не слетает). NB: авто-снятие функции по простою с v0.1.6
  ВЫКЛЮЧЕНО по умолчанию (активная функция держится, пока её не смахнут)

### Исправления по ревью сессии (все закрыты)
- Runaway scroll: intensity зажат в [0.05, 5.0] + clamp maxSpeed ПОСЛЕ множителя
- «Мёртвый» dwell после скролла: advance() прерывает эффекты тика при willFire-перехвате
- AX без таймаута → `AXUIElementSetMessagingTimeout(0.1)` (зависшее приложение не морозит)
- Идемпотентность таймеров (`guard timer == nil`) в Runner/AutoScroller/beginMove

### Доступ к Mac
- SSH: `ssh mishkin@100.126.136.17`, проект в `~/projects/ally-clicker`
- macOS 26.3.1 (arm64), Xcode 26.6 установлен, лицензия принята
- Все 72 теста проходят на Mac (`swift test`) и на Linux-CI
- Сборка без Xcode-проекта: `./macos/App/build-app.sh` → `macos/build/AllyClicker.app`
  (swift build + swiftc против AppKit + codesign стабильной identity)
- Цикл итерации: правка на WSL → commit/push → `ssh … git reset --hard origin/main && ./macos/App/install.sh`
- GUI запускать может только пользователь на самом Mac (SSH `open` работает,
  но скриншоты/GUI-интеракции — нет)

### 🎯 Точка остановки (пауза на Фазе 4 — Settings Window)
Фаза 4.0 (инфраструктура) + большинство 4.1 ГОТОВО вживую:
- Статус-бар иконка (курсор) → меню Settings… / Quit (единственный способ выйти)
- Окно настроек: SwiftUI в NSWindow, тёмная тема, крупные шрифты, группы (GroupBox),
  запоминает позицию (UserDefaults `AllyClickerSettingsFrame`)
- `ValueControl`: слайдер + круглые −/+ + поле, синхронно; пояснение под каждым
- Секции: Timing (шаг 0.01с), Sensitivity, Behavior, Auto-scroll
- Apply (live-apply engine-параметров через updateSettings + rebuildAutoScroller),
  Cancel, Reset to defaults (только поля формы)
- Ревью Фазы 4 отработано: NSWindowDelegate (крестик=Cancel), Reset не трогает
  скрытые поля, rebuildAutoScroller.stop() перед заменой

**СЛЕДУЮЩИЙ ШАГ — доделать Фазу 4:**
- 4.1.5 Редактор панели: состав/порядок `panel.items` (add/remove/reorder),
  width, transparency, «сбросить позицию» + **пересборка панели на лету**
  (applySettings сейчас применяет только engine-параметры, панель НЕ трогает)
- 4.1.6 Выбор KEYBOARD-цели (3 режима) — значение настраивается, действие отложено
- 4.1.7 About (версия, кредиты PNC, ссылка)

Файлы Settings: `App/AllyClicker/Settings/{SettingsView, ValueControl, SettingsModel,
SettingsWindowController}.swift`, `StatusBar/StatusBarController.swift`.
applySettings + rebuildAutoScroller — в `App/AllyClicker/App/AppDelegate.swift`.

---

### Архив: предыдущая точка остановки
- **C1 стабильная подпись — ГОТОВО и проверено.** Keychain `allyclicker.keychain-db`
  (пароль `allyclicker`), self-signed "AllyClicker Self-Signed". `setup-signing.sh`
  настраивает (по SSH), `build-app.sh` подписывает. При пересборке грант не слетает.
  ВАЖНО: при первой выдаче доступа для НОВОЙ подписи надо сбросить старый TCC-грант:
  `tccutil reset Accessibility com.allyclicker.app`, затем включить тумблер заново.
- **Инъекция кликов + Y-flip — ПРОВЕРЕНО вживую, работает.** Point == CGPoint
  (оба top-left), клик попадает точно под курсор. Координаты корректны.
- **Сохранение позиции панели — ГОТОВО и проверено.** Перетащил за ON/OFF →
  positionX/Y пишутся в settings.json → при перезапуске панель на том же месте.
- Debug-хвосты возвращены: панель у правого края (или в сохранённой позиции),
  мягкий гейт Accessibility (панель показывается всегда + алерт если нет доступа).

### Что дальше (не проверено вживую)
- DRAG (двухфазный) на реальном приложении — выделение текста/перемещение
- MIDDLE клик + Auto-Scroll (адаптер CGScrollWheelEvent ещё не подключён)
- KEYBOARD (I3): запуск клавиатуры почти наверняка не работает (прямой запуск
  KeyboardViewer.app не открывает её с ~Catalina) — чинить
- I2: dwell под нагрузкой (фиксированный dt vs wall-clock)

### Что сделано в UI-слое (App/, всё работает вживую)
- `PanelWindow`: nonactivating NSPanel, statusBar level, immune к desktop-reveal
- `PanelViewController`: кнопки из `panel.items`, hit-test (ZoneMapping),
  скользящая красная плашка (ease-in-out 0.25s), анимация collapse/expand,
  зажим рамки в экран, fade плашки с ON/OFF через 1с, режим перемещения панели
- `PanelButton`: иконки проекта (векторные PDF, template), размеры 48/42/36,
  drag-to-move за ON/OFF (с подавлением dwell-toggle во время drag)
- `CursorPolicy`: единая политика курсора по зоне+intent (из onZone-тика)
- `CursorSampler`, `CGMouseInjector`, `KeyboardLauncher`, `DwellRunner` — адаптеры
- `BackgroundCursor`: private SetsCursorInBackground для курсора в фоне
- `ScreenGeometry`: конвенция top-left координат, флип на границе AppKit

### Что дальше (следующая сессия)
1. **Фаза 4 — окно настроек (Settings UI)**: слайдеры/поля для всех параметров
   (AutoMouse/AutoSelect Delay, sensitivity, scroll intensity, idle-disarm,
   redактор панели panel.items, выбор KEYBOARD-цели, transparency). Пока всё
   правится только через `settings.json`.
2. **KEYBOARD — ОТЛОЖЕНО, кнопка сейчас no-op** (на неё ничего не повешено).
   Toggle встроенной Accessibility Keyboard = ключ `com.apple.universalaccess →
   virtualKeyboardOnOff` (через `defaults` реагирует мгновенно; Assistive Control
   = индикатор включённости фичи). Код в `KeyboardLauncher` готов, но toggle из
   нашего процесса вживую не сработал — разобраться позже (cfprefsd/notification
   из фонового приложения?)
3. **I2** — dwell под нагрузкой (фиксированный dt vs wall-clock)
4. Косметика: смена курсора при перемещении панели (не меняется — см. бэклог)

### Новые параметры Settings (правятся через settings.json, UI — Фаза 4)
- `autoScroll.intensity` (дефолт 0.5) — множитель скорости скролла
- `clicks.idleDisarmSeconds` (дефолт 120) — авто-снятие функции после N сек простоя
- `panel.positionX/Y` — сохранённая позиция панели
4. Косметика: смена курсора при перемещении панели (не меняется, см. бэклог plan.md)

---

## Что сделано

- [x] Создан репозиторий: `git@github.com:umkasanki/ally-clicker.git`
- [x] Написан спек: `docs/spec.md`
- [x] Написан план по фазам с чеклистом: `docs/plan.md`
- [x] Проведён анализ DwellClick (форк-идеи в `docs/DwellClick/pr-ideas.md`)
- [x] Подготовлены reference-файлы PNC: `references/point-n-click/`
  - `config/point-n-click-macos-port-brief.md` — технический бриф macOS-порта
  - `config/DwellEngineSpec.swift` — готовая стейт-машина (pure, без macOS API)
  - `config/PNCSettings.swift` — модель настроек (Codable, реальные значения из реестра)
  - `config/pnc-settings-model.json` — настройки в JSON
  - `icons/pnc-icons/` — 14 SVG иконок (click-left, click-right, click-middle, click-double, drag, keyboard, mod-*, power, repeat, scroll, wheel)
  - `icons/PNCIcons.xcassets/` — Xcode asset catalog (PDF иконки)
- [x] Принято решение: **нативное macOS приложение на Swift/AppKit** (не форк DwellClick, не Python)
- [x] Обновлены docs/spec.md, docs/plan.md, docs/context.md под новое направление

---

## Что делать в следующей сессии

**Шаг 1.1 — Создать Xcode проект:**
- Новый macOS App (AppKit, не SwiftUI) — target macOS 14+
- Bundle ID: `com.allyclicker.app` или аналогичный
- Скопировать `DwellEngineSpec.swift` и `PNCSettings.swift` из references в Sources
- Скопировать `PNCIcons.xcassets` в Assets
- Первый milestone: запросить Accessibility permission через `AXIsProcessTrustedWithOptions`, показать алерт если нет

---

## Ключевые решения и договорённости

- **Язык:** Swift (6.3.2 в WSL для ядра, Xcode на Mac для app)
- **Сборка:** гибрид — `AllyClickerCore` это SPM-пакет (корень репо), приложение это
  `App/AllyClicker.xcodeproj` (создаётся на Mac, подключает пакет локальной зависимостью)
- **Архитектура:** ports-and-adapters. Ядро зависит только от протоколов
  (`MouseInjecting`, `CursorSampling`, `ZoneMapping` в `Ports.swift`), macOS даёт адаптеры
- **Геометрия:** свой тип `Point` (не `CGPoint`) → ядро не зависит от CoreGraphics →
  тестируется на Linux/WSL. App-слой конвертирует `CGPoint ↔ Point` на границе адаптеров
- **UI фреймворк:** AppKit (NSPanel, NSStatusItem)
- **Событийный ввод:** `NSEvent.mouseLocation` (чтение, polling 5мс) + `CGEvent.post` (инъекция)
- **Accessibility permission:** обязательно — без него инъекция не работает
- **Конфиг:** JSON через `Settings.Codable`, в `~/Library/Application Support/AllyClicker/`
- **Где что пишется:** ядро + тесты → WSL (сейчас); адаптеры + UI → Mac (позже)
- **Режим редактирования:** редактировать напрямую (по умолчанию, уточнять в начале таска)

---

## Структура проекта (фактическая)

```
ally-clicker/
├── Package.swift                    # SPM: только AllyClickerCore + тесты (WSL+Mac)
├── Sources/AllyClickerCore/         # ЧИСТОЕ ядро — без AppKit/CoreGraphics
│   ├── Geometry.swift               # Point (вместо CGPoint)
│   ├── DwellEngine.swift            # стейт-машина (Action/Zone/Effect nested)
│   ├── Settings.swift               # модель настроек (Codable)
│   ├── SettingsStore.swift          # JSON персистенс
│   └── Ports.swift                  # протоколы: MouseInjecting/CursorSampling/ZoneMapping
├── Tests/AllyClickerTests/
│   └── DwellEngineTests.swift       # 9 тестов (swift test на WSL)
│
├── App/                             # macOS app (Xcode проект создаётся на Mac)
│   ├── README.md                    # инструкция как создать .xcodeproj
│   └── AllyClicker/
│       ├── main.swift
│       ├── App/AppDelegate.swift    # lifecycle + Accessibility check
│       └── Adapters/
│           └── CGMouseInjector.swift  # MouseInjecting → CGEvent
│           # (далее: CursorSampler, PanelZoneMapper, DwellController, Panel/, Settings/, StatusBar/)
│
├── docs/                            # spec.md, plan.md, context.md, DwellClick/
└── references/point-n-click/        # анализ PNC, иконки, бриф
```

---

## Важные детали реализации (из бриф-документа)

### Панель
- `NSPanel` с `.nonactivatingPanel` — не перехватывает фокус при dwell
- Высокий `window.level` (`.floating` или выше) — поверх всех окон
- Позиция: у правого края экрана, настраиваемая Y-позиция

### DwellEngine (state machine)
Реализация в `Sources/AllyClickerCore/DwellEngine.swift` (pure, тесты на WSL):
- **Pure**: принимает `Point + TimeInterval`, возвращает `[Effect]`
- **armed**: текущая активная функция (nil = ничего)
- **Swipe-reset**: при входе курсора в зону панели → `armed = nil` мгновенно
- **Post-action revert**: 3 пути (defaultLeft → .left / autoCancel → nil / repeat)
- **Re-fire gate**: после клика нужно подвигать к новой цели (`moveRadiusPx`),
  иначе стоящий курсор машинганил бы кликами
- **Two-phase DRAG** с защитой: вход в панель при зажатой кнопке → mouseUp
- **Command-кнопки** (`Zone.panelCommand`): ON/OFF и KEYBOARD — не клики, а one-shot
  команды. Dwell → `Effect.runCommand(.togglePanel | .launchKeyboard)`, срабатывает
  один раз за визит (повторно — после ухода с кнопки). Роутятся в `onCommand`
- **Red = armed action**; dwell countdown НЕ рисуется (см. spec §2)

### Инъекция кликов
- `CGEvent(mouseEventSource:mouseType:mouseCursorPosition:mouseButton:)`
- `.post(tap: .cgSessionEventTap)`
- Double click: `.mouseEventClickState = 2`
- Drag: down → move events → up
- Middle click: `.otherMouseDown/.otherMouseUp`, button `.center`
- **Требует Accessibility permission** (`AXIsProcessTrustedWithOptions`)

### Настройки (из реального реестра PNC)
| Параметр | Значение | Описание |
|---|---|---|
| dwellTimeMs | 320 | Задержка выбора кнопки панели → 0.32с |
| dwellTimeMouseMs | 195 | Задержка авто-клика → 0.20с |
| sensitivity | 1 | Радиус допуска дрожания (пиксели) |
| trackerIntervalMs | 5 | Интервал опроса курсора |
| defaultLeft | true | Вернуться к ЛКМ после клика |
| autoCancel | true | Сброс после первого клика |

---

## Ссылки

- Репозиторий: https://github.com/umkasanki/ally-clicker
- Спек: `docs/spec.md`
- План: `docs/plan.md`
- Аналог: https://polital.com/pnc/
- DwellClick (анализ): https://github.com/pilotmoon/DwellClick
- LinearMouse (auto-scroll): https://github.com/linearmouse/linearmouse


---

## Обновление 2026-06-29 — выводы из переписки с автором PNC

Получены и подтверждены ответы Anne York (автор PNC) на 8 вопросов. Полностью внесены в
`docs/spec.md` → раздел «Дополнение по переписке с автором PNC (подтверждено 2026-06-29)».

Ключевое:
- **Dwell над экраном в PNC вычисляется, а не задаётся:**
  `DwellTimeMouse = Int(DwellMultiplier * Sensitivity_Twips / AverageVelocity)`,
  где `AverageVelocity` — из обязательного калибровочного теста.
  → **РЕШЕНО:** формула реализована в ядре (`Settings.Calibration.computedDwellMs`,
  `Settings.effectiveDwellMouseSeconds`), ручной `dwellTimeMouseMs = 195` остаётся
  fallback. Калибровка выключена по умолчанию (`enabled = false`). Осталось на Mac:
  baseline-тест для замера `averageVelocity` и подбор `multiplier` под точки macOS.
- `BaselineFlags` = флаг «калибровка пройдена»; `SensitivityV2` = допуск-радиус (= наш `dwell_radius`).
- **AutoCancel OFF** в PNC: без swipe-отмены (нужен Cancel/другая кнопка). У нас swipe-reset
  оставляем всегда — осознанное улучшение, а не баг.
- `RAMB` = Remote Access Mouse Button (якорь поверх fullscreen) — кандидат в Фазу 5.
- `Left2`/`Middle2` = двойной клик; `RightLeft` = right-затем-left; `UseTimer*` = break-таймер.

⚠️ Reference-бриф `references/point-n-click/config/point-n-click-macos-port-brief.md` создан
до ответов и частично устарел — актуальные выводы см. в `docs/spec.md`.
