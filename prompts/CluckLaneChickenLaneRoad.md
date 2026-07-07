# CluckLaneChickenLaneRoad — Дизайн-документ

## Мета
- **Название:** CluckLaneChickenLaneRoad (UI-бренд: **CLUCK LANE**)
- **Тип:** Arcade reaction / timing game (crossy-road одной кнопкой)
- **Стиль:** RETRO NEON — тёмная ночная трасса, светящиеся неоновые фары, аркадный tension
- **Пресет:** RETRO_NEON
- **Цветовая доминанта:** deep night navy `#0A0A0F` + неоновый magenta `#FF006E` + cyan `#00F5FF`; акценты — chicken-yellow `#FFD23F` (курица/бренд) и safe-green `#39FF14` (безопасная полоса)
- **Платформа:** Flutter (Material 3, `AnimationController`/`Tween`), package `space.bandasoft.clucklane`

## Концепция
CLUCK LANE — быстрая реакционная мини-игра: неоновая курица стоит перед трёхполосной ночной трассой, по которой в ритме проносятся светящиеся машины. Игрок ждёт момента, когда машины на одной из полос замирают, и тапает по безопасной полосе — курица перебегает участок. С каждым успешным переходом трафик ускоряется, нервы натягиваются. Цель — 15 переходов; ошибка (попал под машину или трижды выбрал занятую полосу) — конец забега. Атмосфера: аркадный автомат 80-х, glow, chromatic vibe, короткие адреналиновые сессии.

## Экраны

### 1. LoaderScreen (Splash)
- **Длительность:** РОВНО 8000 мс (`loaderDurationMs = 8000`), затем `FadeTransition` в Menu (~400 мс)
- **Фон:** вертикальный `LinearGradient` `#050508 → #0A0A0F → #12121F` (top→bottom), **темнее и глубже, чем Menu**; поверх — near-opaque overlay `Colors.black.withOpacity(0.86)` + плотный слой из ~40 мелких неоновых «частиц-фар» (маленькие cyan/magenta круги с blur) для уникального pHash относительно Menu. **БЕЗ** Play CTA, БЕЗ чипов.
- **Центральный элемент:** brand-card — тёмная скруглённая панель `#12121F` (radius 28, border 1px `#FF006E33`, magenta glow `BoxShadow`), внутри неоновая курица (`assets/sprite_chicken.png`, 96×96) над стилизованной зеброй-переходом (3 cyan полосы)
- **Анимация входа:** курица `ScaleTransition` 0.6→1.0 (elasticOut, 900 мс) + пульс glow; частицы медленно дрейфуют вверх
- **Текст:** «CLUCK LANE» — hero 44pt, `FontWeight.w900`, letterSpacing 4, цвет `#FF006E` с cyan text-shadow (двойной glow); появляется `FadeTransition` + slide-up 16px
- **Подзаголовок:** «TAP THE SAFE LANE» — 13pt, letterSpacing 3, `#8A8AA0`, uppercase
- **Прогресс-бар:** тонкий (4px) `LinearProgressIndicator`, track `#1A1A2E`, value gradient magenta→cyan, ширина 200; под ним «LOADING…» 11pt `#6C6C82`
- **Переход:** fade-out overlay → `setState(Screen.menu)`

### 2. MenuScreen (Главное меню)
- **Фон:** `Container` с `DecorationImage(AssetImage(bg_menu), BoxFit.cover)` (ночная неоновая трасса сверху) + поверх вертикальный gradient overlay `#0A0A0FCC → #12121F99 → #16213ECC` для читаемости
- **Layout сверху вниз (Column + SafeArea):**
  1. Верхняя полоска (paddingTop под status bar): слева glass-чип с best-score «BEST 09/15», справа маленькая иконка настроек (`Icons.settings`, 22, `#8A8AA0`)
  2. Hero-секция (центр): неоновая курица `assets/sprite_chicken.png` (140×140) с magenta glow, под ней «CLUCK LANE» hero 40pt w900 `#FF006E`, subtitle «CROSS 15 LANES. DON'T GET CLUCKED.» 13pt `#B0B0C4`
  3. Info-row: 2 glass stat-pill в ряд — «GOAL · 15» и «LIVES · 3» (единый `statCard()` widget, accent-dot cyan / magenta)
  4. Подсказка над кнопкой: «TAP A LANE WHEN CARS STOP» 12pt `#8A8AA0`, `padding bottom: 8` (ВЫШЕ CTA — правило #19)
  5. **Primary CTA** «PLAY» (см. ниже)
  6. `Spacer()` + мелкий футер «NEON ARCADE» 10pt `#4A4A5E`
- **Баланс/прогресс:** best-score чип слева сверху («BEST N/15»), формат `NN/15`
- **Кнопка Play:** custom `InkWell` над `Container`: высота 60, radius 18, `LinearGradient` `#FF006E → #FF3D9A`, magenta `BoxShadow` (blur 24, `#FF006E66`), внутри `Row(center)`: `Icon(Icons.play_arrow, size: 28, color: #FFFFFF)` + `SizedBox(width:10)` + `Text('PLAY', 20pt w800, letterSpacing 2)`. Press: `AnimationController` scale 1.0→0.94 (120 мс)
- **Дополнительные элементы:** «HOW TO PLAY» text-button под CTA (открывает лёгкий bottom-sheet с 3 строками правил), тонкая cyan/magenta декоративная линия-разделитель
- **Анимации появления:** курица fade+scale (elasticOut), заголовок slide-up, CTA — задержанный fade (staggered, шаг 120 мс)

### 3. GameScreen (Основной геймплей)
- **Header (fixed, height 72, paddingTop 44 под статус-бар):** `Container` `#0A0A0FE6` + borderBottom 1px `#FF006E22`
  - Левая часть: back-кнопка `Icon(Icons.arrow_back, 24, #B0B0C4)` в glass-круге 40×40
  - Центр: прогресс переходов — «LANE 06 / 15» 16pt w700 `#00F5FF`, под ним тонкий segment-bar из 15 делений (пройденные — safe-green, текущий — cyan pulse, оставшиеся — `#1A1A2E`)
  - Правая часть: жизни — 3 сердца `Icon(Icons.favorite)` 18px, активные `#FF006E`, потерянные `#2A2A3E`
- **Game Area (`Expanded`, flex:1):**
  - Фон — `bg_game` (размытая ночная трасса, низкий контраст) + overlay gradient
  - **Трасса из 3 вертикальных полос (lanes)** во всю ширину game-area, разделённых пунктирными неоновыми линиями (dashed cyan, opacity 0.4). Ширина полосы `= (screenW - 2*16) / 3`. Каждая полоса — тап-зона (`GestureDetector`/`InkWell`).
  - По каждой полосе сверху вниз едут **неоновые машины** (`assets/sprite_car.png`, 72×110, чередующиеся цвета через `ColorFiltered`/оттенки: magenta/cyan/yellow), движение через `AnimationController` (translateY), при «стопе» машина замирает на ~0.7–1.1 c с миганием brake-glow.
  - **Курица** (`assets/sprite_chicken.png`, 64×64) — внизу game-area по центру, glow-подсветка. При успешном тапе безопасной полосы: курица `Tween`-перебежка (hop-arc, 260 мс, scale-bounce) к выбранной полосе, экран трассы «прокручивается» вниз (parallax), счётчик +1.
  - **Индикация безопасности:** полоса, где сейчас безопасно (машины остановились / зазор), подсвечивается мягким `#39FF14` bottom-glow, чтобы игрок мог целиться (сложность в тайминге — окно короткое и сокращается).
  - Визэффекты: neon glow на всех спрайтах (`BoxShadow`/blur), сканлайн-overlay 3% opacity, лёгкий chromatic на заголовке.
- **Controls (fixed, ~150–200, отдельная surface):** `Container` borderTopRadius 24, `#12121F`, borderTop 1px `#FF006E22`
  - Три большие тап-кнопки-дублёра под полосами: «L» / «M» / «R» (по ширине полос, height 64), glass-fill, при тапе — scale + ripple. Это дублирует тап по самой полосе для надёжности (нижняя зона всегда доступна большим пальцем).
  - Под ними — статус-строка: «SPEED x1.4» (растёт с прогрессом) 13pt `#FFD23F`, слева, и «WRONG 1/3» справа `#FF006E`.

### 4. GameOverScreen (Result — win / lose)
- **Фон:** тёмный gradient `#0A0A0F → #12121F` + overlay `bg_menu` blur 0.6; для WIN — дополнительный salut из cyan/magenta частиц (`AnimationController` staggered).
- **Заголовок (через Stack, декор ВНЕ bbox текста — правило #17):**
  - WIN: «YOU MADE IT!» hero 40pt w900 `#39FF14` + cyan glow
  - LOSE: «CLUCKED!» hero 40pt w900 `#FF006E` + magenta glow, под ним причина: «HIT BY A CAR» или «3 WRONG LANES»
- **Stat-row (единый `statCard()`, ≥2 pill):** «CROSSED · NN/15» (accent cyan), «SPEED · xN.N» (accent yellow), «BEST · NN» (accent magenta)
- **CTA:** Primary «PLAY AGAIN» (magenta gradient, тот же стиль что PLAY, содержит слово **AGAIN** — правило #11) → возврат в `game` c reset; Secondary «MENU» (glass, border 1px `#FF006E44`, height 48) → `Screen.menu`
- **Анимация:** заголовок scale-bounce (elasticOut), карточки staggered slide-up, для WIN — конфетти-частицы

## Геймплей

### Механика
- Перед игроком 3 полосы (L / M / R). По каждой полосе с индивидуальным периодом «едут» машины (spawn + движение сверху вниз).
- Каждая полоса циклически проходит фазы: **MOVING** (машина едет, тап = смерть) → **STOP** (машина замерла в стороне / есть безопасный зазор, тап = успех) → снова MOVING. Длительность окна STOP сокращается с ростом уровня.
- Игрок тапает по полосе (или по кнопке-дублёру L/M/R), которая сейчас в фазе STOP/зазор.
- **Успех:** +1 crossing, курица перебегает, `crossings++`, скорость (`speedMultiplier`) растёт по формуле ниже.
- **Ошибка типа 1 (занятая полоса):** тап по полосе в фазе MOVING (нет зазора) → `wrongCount++`. При `wrongCount == 3` → LOSE («3 WRONG LANES»).
- **Ошибка типа 2 (под машину):** если игрок не успел и текущая безопасная полоса «закрылась» пока курица переходила — collision → мгновенный LOSE («HIT BY A CAR»).
- **Победа:** `crossings == 15` → WIN.

### Формула прогрессии
- `speedMultiplier = 1.0 + crossings * 0.12` (на 15-м переходе ≈ x2.68)
- Базовый период цикла полосы `laneCycleMs = 2200`; фактический `= laneCycleMs / speedMultiplier`
- Окно STOP: `stopWindowMs = max(420, 1000 - crossings * 45)` (сжимается с ~1000 мс до ~420 мс)
- Каждая из 3 полос имеет случайный phase-offset, чтобы «безопасная» полоса менялась непредсказуемо (генерация детерминированного псевдо-рандома от seed, без `Random()` в build).

### Состояния игры (enum `GameState`)
- **idle** — курица внизу, полосы «дышат», подсказка «TAP THE SAFE LANE» pulse; ждём первый тап
- **playing** — активный цикл машин, реакция на тапы, счётчик/скорость обновляются
- **crossing** — короткая анимация перебежки курицы (260 мс), input заблокирован
- **win** — переход в GameOverScreen (WIN)
- **lose** — вспышка красного overlay (140 мс) → GameOverScreen (LOSE)

### Прогресс и «валюта» (без денег — аркадный счёт)
- Основной счётчик: **crossings 0…15** (формат `NN/15`)
- Жизни: **3** (визуально сердца), тратятся только через 3-strike wrong-lane; попадание под машину — instant lose
- Best score: `NN/15`, хранится в памяти сессии (persist опционально через `shared_preferences`, НЕ обязательно для MVP)
- Формат отображения: `LANE 06 / 15`, `SPEED x1.4`, `WRONG 1/3`, `BEST 09`

## Визуальный дизайн

### Палитра (RETRO_NEON + override акцентов)
- Background (deepest): `#0A0A0F`
- Surface / cards: `#12121F`
- Surface-alt / lanes: `#1A1A2E`
- Panel-alt: `#16213E`
- Primary accent (magenta): `#FF006E`
- Secondary accent (cyan): `#00F5FF`
- Override — brand/chicken: `#FFD23F` (yellow)
- Override — safe lane: `#39FF14` (green)
- Text primary: `#F2F2F8`
- Text secondary: `#B0B0C4`
- Text muted: `#6C6C82`

### Типографика (ThemeData.textTheme, RETRO_NEON шрифты — Orbitron/аналог для hero, system sans для body)
- Hero: 40–44pt, `FontWeight.w900`, letterSpacing 3–4 (neon glow shadows)
- Заголовки: 20–24pt, w700–w800, letterSpacing 1.5
- Body: 15pt, w500
- Caption/label: 10–13pt uppercase, letterSpacing 1.2–3
- Числа/Score: 16–22pt tabular, w800, цветные (cyan/yellow/magenta)

### Эффекты и декор
- Двойной neon glow (`BoxShadow` magenta + cyan) на hero-тексте и спрайтах
- Dashed lane-lines cyan opacity 0.4; безопасная полоса — bottom-glow green
- Дрейфующие частицы-фары на Loader/Menu
- Сканлайн overlay 3% + тонкая vignette по краям game-area
- Brake-glow (красно-magenta) на замирающих машинах

## Анимации

### Обязательные
1. **Loader → Menu:** fade-out overlay (~400 мс)
2. **Menu → Game:** fade + slight scale-in (300 мс)
3. **Нажатие кнопки:** scale 1.0→0.94 spring (120 мс)
4. **Основное действие (переход курицы):** hop-arc Tween scale-bounce (260 мс, curve `easeOutBack`) + parallax-scroll трассы
5. **Выигрыш:** confetti-частицы + hero scale-bounce (elasticOut, 900 мс)
6. **Обновление прогресса:** segment-bar deления pulse при +1, счётчик LANE — быстрый count-up flash cyan
7. **Машины:** непрерывный translateY через `AnimationController`, фаза STOP — мигание brake-glow (2 цикла)

### Timing
- Spring/press: duration 120 мс, curve `easeOut` (Flutter Tween-эквивалент tension≈300/friction≈20)
- Fade duration: 300–400 мс
- Crossing (game action): 260 мс
- Lane cycle: 2200 мс / speedMultiplier
- Confetti: 1200 мс staggered

## Компоненты

### Список компонентов (Flutter widgets)
1. **NeonButton** — Primary/Secondary CTA (`InkWell`+gradient `Container`+glow), props: `label`, `icon?`, `variant`, `onTap` (иконки строго `size:24/28`, правило #21)
2. **StatCard** — единый glass-pill (accent-dot + big value + label), props: `value`, `label`, `accentColor` (правило #22, БЕЗ AI-PNG внутри)
3. **LaneColumn** — одна из 3 полос: рендер машин + tap-зона + safe-glow, props: `laneIndex`, `phase`, `speedMultiplier`, `onTap`
4. **CarSprite** — `Image.asset(sprite_car)` с neon glow + brake-flash, props: `tint`, `offsetY`, `isStopped`
5. **ChickenSprite** — `Image.asset(sprite_chicken)` с hop-анимацией, props: `laneX`, `state`
6. **ProgressSegmentBar** — 15-делений прогресс-бар перехода, props: `crossings`
7. **LivesRow** — 3 сердца, props: `lives`
8. **BrandTitle** — hero neon-текст с двойным glow, props: `text`, `size`
9. **NeonParticles** — дрейфующие частицы (Loader/Menu/Win), props: `count`, `colors`
10. **HowToPlaySheet** — bottom-sheet с 3 правилами

### Иерархия файлов (Flutter)
```
lib/
├── main.dart                  ← MaterialApp + enum Screen state-machine (loader|menu|game|gameover)
├── theme.dart                 ← ThemeData M3, ColorScheme.fromSeed(#FF006E), textTheme, name: 'RETRO_NEON'
├── assets.dart                ← class AppAssets { icon, bgMenu, bgGame, bgLoader, chicken, car }
├── screens/
│   ├── loader_screen.dart
│   ├── menu_screen.dart
│   ├── game_screen.dart
│   └── game_over_screen.dart
├── widgets/
│   ├── neon_button.dart
│   ├── stat_card.dart
│   ├── lane_column.dart
│   ├── car_sprite.dart
│   ├── chicken_sprite.dart
│   ├── progress_segment_bar.dart
│   ├── lives_row.dart
│   ├── brand_title.dart
│   └── neon_particles.dart
└── game/
    ├── game_config.dart       ← loaderDurationMs=8000, goal=15, lives=3, формулы скорости
    └── game_controller.dart   ← ChangeNotifier: state, crossings, wrongCount, lane phases, tick-loop
assets/                        ← icon_1024, bg_loader, bg_menu, bg_game, sprite_chicken, sprite_car, button_cta
```

## Иконка приложения
- **Фон:** тёмный radial gradient `#12121F → #0A0A0F`
- **Символ:** ОДИН объект — глянцевая 3D неоновая курица (chicken-yellow `#FFD23F`) с magenta/cyan rim-glow, по центру, crisp
- **Стиль:** glossy 3D render, neon rim light, простой градиентный фон, БЕЗ текста, БЕЗ сцены/дороги/машин (single hero subject)

## Asset Manifest (для Step 1.5 — assets.json)
- `icon_1024` (icon) — glossy 3D neon chicken, chicken-yellow, magenta+cyan rim glow, centered, dark radial gradient bg, crisp, no text
- `bg_loader` (bg) — vertical 9:16 dark neon night highway, magenta/cyan glow, cinematic, no text, no UI
- `bg_menu` (bg) — vertical 9:16 neon retro night road with glowing cars, vibrant magenta and cyan, 3D render, no text
- `bg_game` (bg) — vertical 9:16 soft blurred dark neon 3-lane road top-down, low contrast for UI overlay, no text
- `sprite_chicken` (sprite) — one single cute cartoon neon chicken, glossy 3D, centered icon, isolated on plain white, no other objects
- `sprite_car` (sprite) — one single cute cartoon neon retro car top view, glossy 3D, centered icon, isolated on plain white, no other objects
- `button_cta` (button) — horizontal game CTA button background, magenta-to-cyan neon gradient, glossy, rounded, no text
