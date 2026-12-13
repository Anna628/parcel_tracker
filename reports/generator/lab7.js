const path = require('path');
const R = require('./lib');
const { p, rich, h, h2, li, slice, read, table, placeholder, caption, imageGrid, titlePage } = R;

const ROOT = process.argv[2];
const L = path.join(ROOT, 'lab7');
const f = (rel) => path.join(L, rel);
const shot = (name) => path.join(L, 'screenshots', `${name}.png`);

let n = 0;
const L_ = (title, text) => R.listing(++n, title, text);
let fig = 0;
const grid = (items, width) => {
  const g = imageGrid(items, fig + 1, width);
  fig += items.length;
  return g;
};
const todo = (what) => [placeholder(what), caption(`Рис. ${++fig} – ${what}`)];

const children = [
  ...titlePage({
    labNo: 7,
    topic: 'Налаштування середовищ та CI/CD для тестування та розгортання застосунку',
    student: 'Лук’яненко А. Є.',
    group: 'ПЗ-33',
    teacher: 'Угриновський Б. В.',
  }),

  rich('**Тема.** Налаштування середовищ та CI/CD для тестування та розгортання застосунку.'),
  rich('**Мета.** Ознайомитися із принципами налаштування середовищ виконання застосунків та навчитися налаштовувати CI/CD для тестування та розгортання застосунків.'),

  h('ПОСТАНОВКА ЗАВДАННЯ'),
  li('Налаштувати підтримку двох конфігурацій Flutter-застосунку – dev (development) та prod (production) – для цільової платформи Android за допомогою Flutter Flavors (Android Product Flavors). Конфігурації мають відрізнятися щонайменше одним параметром і запускатися відповідними командами Flutter без ручного редагування коду.', { numbered: 1 }),
  li('Налаштувати CI/CD для автоматичного збирання застосунку для Android з доставкою через Firebase App Distribution. Workflow має отримувати вихідний код, встановлювати залежності, виконувати flutter analyze і flutter test та збирати застосунок з однією з конфігурацій без ручного редагування коду.', { numbered: 1 }),

  h('ОТРИМАНІ РЕЗУЛЬТАТИ'),
  p('Роботу виконано в застосунку ParcelTrack із лабораторних №5–6 (менеджер стану Provider, Cloud Firestore, Cloud Storage, REST API Нової Пошти). Для лабораторної №7 застосунок скопійовано в окрему папку lab7/ того самого Git-репозиторію, тож попередні роботи лишилися без змін. Цільова платформа – Android, CI/CD-платформа – GitHub Actions, доставка – Firebase App Distribution.'),

  // ---------- 1 ----------
  h2('Завдання 1. Конфігурації dev та prod'),
  p('Використано обидва механізми, описані в методичних вказівках. Android Product Flavors задають платформні параметри збирання: назву застосунку в лаунчері та суфікс версії. Конфігураційні файли env/dev.json та env/prod.json, що передаються параметром --dart-define-from-file, задають параметри для Dart-коду: назву, журнал змін стану, аналітику та стрічку середовища. Обидві конфігурації працюють з одним Firebase-проєктом, як дозволяє завдання.'),
  caption('Таблиця 1 – Відмінності між конфігураціями', { align: 'left', keepNext: true }),
  table(['Параметр', 'dev', 'prod'], [
    ['Android flavor (--flavor)', 'dev', 'prod'],
    ['Назва застосунку в Android', 'ParcelTrack Dev', 'ParcelTrack'],
    ['versionName', '1.0.0-dev', '1.0.0'],
    ['Конфігураційний файл', 'env/dev.json', 'env/prod.json'],
    ['APP_ENV', 'dev', 'prod'],
    ['ENABLE_LOGGING (журнал змін моделей Provider)', 'true', 'false'],
    ['ENABLE_ANALYTICS (Analytics, Crashlytics)', 'false', 'true'],
    ['SHOW_ENV_BANNER (стрічка «DEV»)', 'true', 'false'],
  ], [0.46, 0.27, 0.27]),
  ...L_('Android Product Flavors (android/app/build.gradle.kts, фрагмент)', slice(f('android/app/build.gradle.kts'), /Лабораторна №7/, /^    }$/)),
  ...L_('Назва застосунку з flavor (android/app/src/main/AndroidManifest.xml, фрагмент)', slice(f('android/app/src/main/AndroidManifest.xml'), /<application/, /android:icon/)),
  ...L_('Конфігураційний файл середовища dev (env/dev.json)', read(f('env/dev.json'))),
  ...L_('Конфігураційний файл середовища prod (env/prod.json)', read(f('env/prod.json'))),
  p('Клас AppConfig читає параметри за допомогою String.fromEnvironment та bool.fromEnvironment. Якщо env-файл не передано, середовище визначається за flavor (константа appFlavor), а за відсутності flavor – prod, щоб випадкова збірка без параметрів не вмикала налагоджувальних функцій.', { before: 120 }),
  ...L_('Конфігурація середовища (lib/config/app_config.dart, фрагмент)', slice(f('lib/config/app_config.dart'), /^\/\/\/ Середовище, у якому/, /^  bool get isDev/)),
  ...L_('Журнал змін моделей стану Provider у dev (lib/config/app_config.dart, фрагмент)', slice(f('lib/config/app_config.dart'), /^\/\/\/ Журнал змін стану/, /^}$/)),
  ...L_('Застосування конфігурації під час запуску (lib/main.dart, фрагменти)', [
    slice(f('lib/main.dart'), /Лабораторна №7: параметри середовища/, /setCrashlyticsCollectionEnabled/),
    '  ...',
    slice(f('lib/main.dart'), /final auth = logStateChanges\(/, /^  \);$/),
    '  ...',
    slice(f('lib/main.dart'), /Provider<AppConfig>.value/, /Репозиторії \(впровадження/),
    '  ...',
    slice(f('lib/main.dart'), /builder: \(context, child\) \{/, /return app;/),
  ].join('\n')),
  p('Команди запуску та збирання для кожної конфігурації:', { before: 120 }),
  ...R.code([
    'flutter run --flavor dev  --dart-define-from-file=env/dev.json',
    'flutter run --flavor prod --dart-define-from-file=env/prod.json',
    '',
    'flutter build apk --release --flavor dev  --dart-define-from-file=env/dev.json',
    'flutter build apk --release --flavor prod --dart-define-from-file=env/prod.json',
    '',
    '# запуск на емуляторі одним скриптом (сам стартує AVD Pixel_7):',
    '.\\run_emulator.ps1               # dev',
    '.\\run_emulator.ps1 -Flavor prod  # prod',
  ].join('\n')),
  p('Для зручності створено скрипт run_emulator.ps1: якщо жоден пристрій не підключено, він запускає емулятор Android, чекає повного завантаження системи (sys.boot_completed) і виконує flutter run з потрібними параметрами. Для VS Code додано конфігурації запуску «ParcelTrack DEV» і «ParcelTrack PROD» у .vscode/launch.json.', { before: 120 }),
  p('Результати перевірки. Обидві конфігурації запущено на емуляторі Pixel 7: dev – встановленням release-APK, зібраного командою flutter build apk --release --flavor dev (55,5 МБ), prod – скриптом run_emulator.ps1 -Flavor prod. У dev у правому верхньому куті є стрічка «DEV», а в системних відомостях про застосунок – назва «ParcelTrack Dev» і версія 1.0.0-dev; у prod стрічки немає, назва «ParcelTrack», версія 1.0.0.'),
  grid([
    { file: shot('emulator_dev_login'), caption: 'dev на емуляторі: стрічка «DEV»' },
    { file: shot('emulator_dev_appinfo'), caption: 'dev: назва «ParcelTrack Dev»' },
    { file: shot('emulator_prod_login'), caption: 'prod на емуляторі' },
    { file: shot('emulator_prod_appinfo'), caption: 'prod: назва «ParcelTrack»' },
    { file: shot('dev_3_profile'), caption: 'Профіль у dev: аналітику вимкнено, журнал увімкнено' },
    { file: shot('prod_3_profile'), caption: 'Профіль у prod: аналітику ввімкнено' },
  ]),
  p('Автоматичні тести конфігурації (test/app_config_test.dart) та всі тести застосунку проходять з обома env-файлами: flutter test --dart-define-from-file=env/dev.json і з env/prod.json – по 12 тестів.'),

  // ---------- 2 ----------
  h2('Завдання 2. CI/CD у GitHub Actions'),
  p('Workflow описано у файлі .github/workflows/lab7-android.yml репозиторію застосунку (GitHub-репозиторій із лабораторної №3). Він складається з двох завдань (jobs). Завдання build виконується на runner ubuntu-latest: отримує код, встановлює Java 17 і Flutter 3.47.5, завантажує залежності, виконує статичний аналіз і тести, збирає release-APK з конфігурацією dev і зберігає його як артефакт. Завдання distribute запускається лише після успішного build і передає APK тестувальникам через Firebase App Distribution. Якщо аналіз або тести завершаться помилкою, збирання та доставка не виконуються.'),
  caption('Таблиця 2 – Етапи Workflow', { align: 'left', keepNext: true }),
  table(['Етап', 'Дія'], [
    ['Trigger', 'push / pull request зі змінами в lab7/ (dev) або ручний запуск з вибором dev чи prod'],
    ['Checkout', 'actions/checkout – отримання вихідного коду'],
    ['Середовище', 'actions/setup-java (JDK 17), subosito/flutter-action (Flutter 3.47.5, кеш SDK)'],
    ['Залежності', 'flutter pub get'],
    ['Перевірки', 'flutter analyze; flutter test --dart-define-from-file=env/dev.json'],
    ['Збирання', 'flutter build apk --release --flavor dev --dart-define-from-file=env/dev.json'],
    ['Артефакт', 'actions/upload-artifact – APK зберігається 14 днів'],
    ['Доставка', 'Firebase App Distribution (група тестувальників testers)'],
  ], [0.22, 0.78]),
  p('Конфігурація вибирається без зміни коду: змінна FLAVOR дорівнює dev для автоматичних запусків або значенню, обраному під час ручного запуску, і передається у параметри --flavor та --dart-define-from-file. Значення перевіряється окремим кроком (дозволено лише dev і prod). Для доставки використовується секрет FIREBASE_SERVICE_ACCOUNT – JSON-ключ сервісного акаунта Google Cloud з роллю «Firebase App Distribution Admin»; він зберігається в GitHub Secrets і не потрапляє в репозиторій чи журнали. Ідентифікатор Android-програми у Firebase секретом не є (він міститься в google-services.json). Для CI змінено вибір NDK: на runner-і використовується стандартна версія Flutter (змінна CI=true).'),
  ...L_('Workflow GitHub Actions (.github/workflows/lab7-android.yml)', read(path.join(ROOT, '.github/workflows/lab7-android.yml'))),
  p('Налаштування доставки: у Firebase Console → App Distribution створюється група тестувальників testers; у Google Cloud Console – сервісний акаунт з роллю Firebase App Distribution Admin і JSON-ключ, який додається в GitHub → Settings → Secrets and variables → Actions як секрет FIREBASE_SERVICE_ACCOUNT. Якщо секрет не задано, завдання distribute завершується попередженням без доставки, а APK лишається доступним як артефакт.', { before: 120 }),
  p('Результати виконання. Workflow інтегровано з GitHub-репозиторієм застосунку (github.com/Anna628/parcel_tracker) і запущено автоматично після push у гілку зі змінами в lab7/. Запуск №2 (коміт 0ab3cb8) завершився успішно: завдання build виконано за 9 хв 36 с – статичний аналіз без зауважень, усі 12 тестів пройдено, зібрано release-APK у конфігурації dev; артефакт parceltrack-dev-2.apk розміром 27,1 МБ збережено в GitHub Actions. Попередній запуск №1 зупинився на кроці flutter analyze через попередження в генераторі скриншотів (тестовий API поза папкою test/) – після виключення цієї папки з аналізу workflow проходить; так CI не допустив збирання коду, що не пройшов перевірку.'),
  R.caption('Таблиця 3 – Результати запуску №2 Workflow', { align: 'left', keepNext: true }),
  table(['Крок', 'Результат'], [
    ['Checkout, Java 17, Flutter 3.47.5', 'успішно'],
    ['Validate flavor (dev)', 'успішно'],
    ['flutter pub get', 'успішно'],
    ['flutter analyze', 'успішно, зауважень немає'],
    ['flutter test --dart-define-from-file=env/dev.json', 'успішно, 12 тестів'],
    ['flutter build apk --release --flavor dev', 'успішно'],
    ['Upload artifact', 'parceltrack-dev-2.apk, 27,1 МБ'],
    ['Firebase App Distribution', 'пропущено до додавання секрету FIREBASE_SERVICE_ACCOUNT'],
  ], [0.55, 0.45]),
  ...todo('GitHub → Settings → Secrets and variables → Actions: секрет FIREBASE_SERVICE_ACCOUNT'),
  ...todo('GitHub Actions: успішний запуск №2 «Lab 7 · Android CI/CD» (jobs build і distribute)'),
  ...todo('GitHub Actions: кроки завдання build (analyze, test, build APK dev)'),
  ...todo('GitHub Actions: артефакт parceltrack-dev-2.apk'),
  ...todo('Firebase Console → App Distribution: реліз 1.0.0-dev від GitHub Actions'),

  h('ВИСНОВКИ'),
  p('У ході лабораторної роботи застосунок ParcelTrack налаштовано для роботи у двох середовищах. Android Product Flavors dev і prod відрізняють збірки на рівні платформи (назва застосунку, суфікс версії), а конфігураційні файли env/dev.json і env/prod.json, передані через --dart-define-from-file, керують поведінкою Dart-коду: у dev увімкнено журнал змін моделей стану Provider і стрічку середовища та вимкнено Firebase Analytics і Crashlytics, щоб тестові запуски не впливали на статистику. Перемикання між середовищами виконується лише параметрами команд Flutter, що підтверджено запуском обох конфігурацій на емуляторі та автоматичними тестами.'),
  p('Налаштовано CI/CD у GitHub Actions: після кожної зміни застосунку workflow отримує код, встановлює Flutter і залежності, виконує статичний аналіз і тести, збирає release-APK у конфігурації dev, зберігає його як артефакт і, за наявності секрету сервісного акаунта, доставляє тестувальникам через Firebase App Distribution. Облікові дані для доставки зберігаються в GitHub Secrets, а не в репозиторії. Також створено скрипт run_emulator.ps1, який одним викликом запускає емулятор і застосунок з потрібною конфігурацією.'),
];

R.save(R.buildDocument(children), path.join(ROOT, 'reports', 'Звіт_Лабораторна_7.docx'));
