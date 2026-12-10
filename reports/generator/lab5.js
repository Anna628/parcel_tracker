const fs = require('fs');
const path = require('path');
const R = require('./lib');
const { p, rich, h, h2, li, slice, read, listing, imageGrid, titlePage, table } = R;

const ROOT = process.argv[2]; // корінь worktree
const L = path.join(ROOT, 'lab5');
const f = (rel) => path.join(L, rel);
const shots = (name) => path.join(L, 'screenshots', `${name}.png`);

function tree(dir, prefix = '') {
  const items = fs.readdirSync(dir, { withFileTypes: true })
    .filter((d) => !d.name.startsWith('.'))
    .sort((a, b) => (b.isDirectory() - a.isDirectory()) || a.name.localeCompare(b.name));
  return items.flatMap((d, i) => {
    const last = i === items.length - 1;
    const line = `${prefix}${last ? '└── ' : '├── '}${d.name}${d.isDirectory() ? '/' : ''}`;
    return d.isDirectory() ? [line, ...tree(path.join(dir, d.name), prefix + (last ? '    ' : '│   '))] : [line];
  });
}

let n = 0; // лістинги
const L_ = (title, text) => R.listing(++n, title, text);

const screens = [
  ['01_login', 'Екран входу'],
  ['02_sign_up', 'Екран реєстрації'],
  ['03_parcels_all', 'Головний екран: вкладка «Посилки», фільтр «Усі»'],
  ['04_parcels_in_transit', 'Фільтр «У дорозі»'],
  ['05_parcels_archive', 'Фільтр «Архів»'],
  ['06_sort_sheet', 'Вибір сортування списку'],
  ['07_parcels_sorted_by_name', 'Список, відсортований за назвою'],
  ['08_parcels_search', 'Пошук за номером відстеження'],
  ['09_parcel_details', 'Екран перегляду посилки'],
  ['10_parcel_edit', 'Екран редагування посилки (новий)'],
  ['11_parcel_create', 'Екран створення посилки'],
  ['12_profile', 'Вкладка «Профіль»'],
  ['13_profile_edit', 'Екран редагування профілю (новий)'],
  ['14_phone_number', 'Зміна номера телефону'],
  ['15_change_password', 'Зміна пароля'],
  ['16_language_dialog', 'Вибір мови інтерфейсу'],
  ['17_profile_uk_dark', 'Профіль: українська мова, темна тема (збережено в SharedPreferences)'],
  ['18_parcels_uk_dark', 'Список посилок у темній темі'],
].map(([file, caption]) => ({ file: shots(file), caption }));

const children = [
  ...titlePage({
    labNo: 5,
    topic: 'Робота з локальними даними та керування станом',
    student: 'Лук’яненко Анна',
    group: 'ПЗ-___',
    teacher: 'Угриновський Б.',
  }),

  rich('**Тема.** Робота з локальними даними та керування станом.', { noIndent: false }),
  rich('**Мета.** Здобути практичні навички збереження локальних даних і побудови реактивних, керованих станом застосунків на Flutter.'),

  h('ПОСТАНОВКА ЗАВДАННЯ'),
  li('Зробити екрани застосунку, які залишилось реалізувати відповідно до дизайну з лабораторної роботи №2 (без бізнес-логіки), та подати скриншоти кожної вкладки головного екрана і сторінок перегляду, створення та редагування всіх об’єктів даних.', { numbered: 1 }),
  li('Реалізувати спискові структури на статичних («hardcoded») даних за допомогою ListView, GridView або CustomScrollView, разом із фільтруванням і сортуванням; навести код двох нових екранів.', { numbered: 1 }),
  li('Інтегрувати Provider або BLoC для керування станом: реєстрації та логіну, профілю користувача, завантаження списків, створення, редагування та видалення даних.', { numbered: 1 }),
  li('Додати збереження користувацьких даних на пристрої та показати код сховища і його використання.', { numbered: 1 }),
  li('Показати структуру пакетів проєкту.', { numbered: 1 }),

  h('ОТРИМАНІ РЕЗУЛЬТАТИ'),
  p('Лабораторну роботу виконано як окрему програму в папці lab5/ репозиторію. Вона створена на основі застосунку ParcelTrack з лабораторних робіт №3–4 (трекер поштових відправлень: Нова Пошта, Укрпошта, DHL), код яких лишився без змін у корені репозиторію. Для керування станом обрано BLoC (пакет flutter_bloc), для локального збереження – SharedPreferences.'),

  // ---------- 1 ----------
  h2('Завдання 1. Екрани застосунку'),
  p('До наявних екранів додано екран редагування посилки, екран редагування профілю та вибір сортування списку. Екран додавання посилки перероблено в універсальну форму ParcelFormScreen, яка працює в режимах створення та редагування. Головний екран має дві вкладки: «Посилки» і «Профіль». Скриншоти отримано автоматично з робочого застосунку тестом test_screenshots/screenshots_test.dart, який проходить сценарій користувача з тими самими BLoC-ами та «захардкодженими» даними.'),
  imageGrid(screens, 1),

  // ---------- 2 ----------
  h2('Завдання 2. Спискові структури та нові екрани'),
  p('Дані посилок задано статично в класі InMemoryParcelsRepository (5 записів, один з них в архіві). Репозиторій імітує мережеву затримку і через Stream повідомляє про всі зміни списку, тому створення, редагування та видалення одразу видно на головному екрані.'),
  p('Список посилок побудовано на CustomScrollView: заголовок, поле пошуку та фільтри – це SliverList.list, а картки посилок – лінивий SliverList.separated, який створює елементи лише при появі на екрані. Реалізовано пошук за номером відстеження чи назвою, фільтри «Усі / У дорозі / Доставлено / Архів» та сортування «Спочатку нові / Спочатку старі / За назвою / За статусом». Логіку фільтрування та сортування винесено в стан ParcelsState (геттер visible).'),
  ...L_('Репозиторій посилок і статичні дані (services/parcels_repository.dart, фрагмент)', slice(f('lib/services/parcels_repository.dart'), /abstract interface class ParcelsRepository/, /^  static List<Parcel> _seed/)),
  ...L_('Екран зі списком об’єктів на сліверах (screens/parcels_screen.dart, фрагмент)', slice(f('lib/screens/parcels_screen.dart'), /^  @override$/, /^class _EmptyState/).split('\n').slice(0, -1).join('\n')),
  ...L_('Екран редагування об’єкта даних (screens/parcel_form_screen.dart, фрагмент)', slice(f('lib/screens/parcel_form_screen.dart'), /^class ParcelFormScreen/, /^  Widget _buildForm/).split('\n').slice(0, -1).join('\n')),

  // ---------- 3 ----------
  h2('Завдання 3. Керування станом за допомогою BLoC'),
  p('Застосунок використовує BLoC-архітектуру з патерном Repository. Репозиторії передаються в дерево віджетів через MultiRepositoryProvider, глобальні BLoC-и – через MultiBlocProvider. Локальні BLoC-и форм (LoginBloc, SignUpBloc, CreateParcelBloc, UpdateParcelBloc, ChangePasswordCubit) створюються BlocProvider-ом на рівні екрана і закриваються разом із ним.'),
  R.table(['Менеджер стану', 'Події', 'Стани', 'Відповідальність'], [
    ['AuthBloc', 'AuthStarted, AuthLogoutRequested', 'AuthUnknown, Authenticated, Unauthenticated', 'Сеанс користувача (3.1)'],
    ['LoginBloc', 'LoginSubmitted, LoginWithGoogleRequested, PasswordResetRequested', 'LoginInitial, LoginLoading, LoginSuccess, LoginError, PasswordResetSent', 'Вхід (3.1)'],
    ['SignUpBloc', 'SignUpSubmitted, SignUpWithGoogleRequested', 'SignUpInitial, SignUpLoading, SignUpSuccess, SignUpError', 'Реєстрація (3.1)'],
    ['ProfileBloc', 'ProfileRequested, ProfileNameChanged, ProfilePhoneChanged, ProfilePhotoChanged, ProfileCleared', 'ProfileState (initial, loading, ready, saving, saved, failure)', 'Профіль (3.2)'],
    ['ParcelsBloc', 'ParcelsSubscriptionRequested, ParcelsRefreshed, ParcelsFilterChanged, ParcelsQueryChanged, ParcelsSortChanged, ParcelArchiveToggled, ParcelDeleted', 'ParcelsState (initial, loading, success, failure)', 'Список, фільтри, архів, видалення (3.3, 3.4)'],
    ['CreateParcelBloc / UpdateParcelBloc', 'CreateParcelSubmitted / UpdateParcelSubmitted', 'ParcelCreating, ParcelCreateSuccess, ParcelCreateError / ParcelUpdating, ParcelUpdateSuccess, ParcelUpdateError', 'Створення та редагування (3.4)'],
    ['SettingsCubit, ChangePasswordCubit', '– (методи Cubit)', 'AppSettings, ChangePasswordState', 'Налаштування, зміна пароля'],
  ], [0.2, 0.3, 0.3, 0.2]),
  ...L_('Сеанс користувача (bloc/auth_bloc.dart)', read(f('lib/bloc/auth_bloc.dart'))),
  ...L_('Вхід користувача (bloc/login_bloc.dart, BLoC)', slice(f('lib/bloc/login_bloc.dart'), /^class LoginBloc/, null)),
  ...L_('Профіль користувача (bloc/profile_bloc.dart)', read(f('lib/bloc/profile_bloc.dart'))),
  ...L_('Список посилок (bloc/parcels_bloc.dart, події та BLoC)', slice(f('lib/bloc/parcels_bloc.dart'), /^\/\/ -+ BLoC/, null)),
  ...L_('Створення та редагування (bloc/parcel_form_blocs.dart)', read(f('lib/bloc/parcel_form_blocs.dart'))),
  p('Використання станів у віджетах: RepositoryProvider та BlocProvider у корені застосунку, BlocListener для завантаження профілю і посилок після входу, BlocBuilder для вибору стартового екрана, BlocConsumer на екрані входу, context.select для точкового підписування на частину стану.', { before: 120 }),
  ...L_('Надання репозиторіїв і BLoC-ів (main.dart)', slice(f('lib/main.dart'), /^class ParcelTrackerApp/, /^class _AppView extends/).split('\n').slice(0, -1).join('\n')),
  ...L_('BlocBuilder для вибору екрана за станом сеансу (main.dart)', slice(f('lib/main.dart'), /home: BlocBuilder/, /^      \),$/)),
  ...L_('BlocConsumer на екрані входу (screens/login_screen.dart)', slice(f('lib/screens/login_screen.dart'), /^class LoginScreen/, /builder: \(context, state\) => _buildForm/)),

  // ---------- 4 ----------
  h2('Завдання 4. Збереження даних на пристрої'),
  p('Для локальних даних використано SharedPreferences, обгорнутий у клас LocalStorage, щоб усі ключі та формати були в одному місці. На пристрої зберігаються: прапорець «Запам’ятати мене» (без нього сеанс завершується після перезапуску), налаштування застосунку (мова, темна тема, сповіщення), а також номер телефону та ім’я користувача, яких немає у Firebase Auth. Токен авторизації окремо не зберігається, бо Firebase Auth керує ним сам.'),
  ...L_('Локальне сховище (services/local_storage.dart)', read(f('lib/services/local_storage.dart'))),
  ...L_('Використання сховища в SettingsCubit (bloc/settings_cubit.dart)', read(f('lib/bloc/settings_cubit.dart'))),
  ...L_('Використання сховища в репозиторії профілю (services/profile_repository.dart)', slice(f('lib/services/profile_repository.dart'), /^class LocalProfileRepository/, null)),
  p('Перевірку роботи сховища виконує юніт-тест: після зміни теми та мови новий екземпляр SettingsCubit (як після перезапуску) читає збережені значення. Усі 6 тестів проєкту (flutter test) проходять успішно.', { before: 120 }),

  // ---------- 5 ----------
  h2('Завдання 5. Структура пакетів проєкту'),
  ...L_('Структура каталогу lib/ після виконання роботи', ['lib/', ...tree(f('lib'))].join('\n')),
  table(['Пакет', 'Вміст'], [
    ['bloc/', 'BLoC-и та Cubit-и: події, стани, бізнес-логіка'],
    ['models/', 'Моделі даних Parcel, ParcelDraft, AppUser'],
    ['services/', 'Репозиторії (посилки, профіль, авторизація), LocalStorage, демо-сервіси'],
    ['screens/', 'Екрани застосунку'],
    ['widgets/', 'Спільні віджети та діалоги'],
    ['l10n/, theme/', 'Рядки інтерфейсу UA/EN, кольори та тема'],
  ], [0.25, 0.75]),

  h('ВИСНОВКИ'),
  p('У ході лабораторної роботи застосунок ParcelTrack переведено на архітектуру BLoC із патерном Repository. Стан сеансу, входу та реєстрації, профілю, списку посилок і форм створення та редагування винесено з віджетів у окремі BLoC-и й Cubit-и, які отримують залежності через RepositoryProvider. Інтерфейс лише надсилає події та перебудовується через BlocBuilder, BlocConsumer і context.select, а одноразові дії (повідомлення, закриття екрана) виконуються в BlocListener.'),
  p('Додано екрани редагування посилки та профілю, сортування списку; головний список реалізовано на CustomScrollView зі сліверами, що дозволяє поєднувати заголовок, фільтри та лінивий список в одному скролі. Спискові дані поки що статичні, але через інтерфейс ParcelsRepository їх можна замінити на хмарну базу без змін у BLoC-ах та UI.'),
  p('Налаштування та дані профілю зберігаються на пристрої за допомогою SharedPreferences і відновлюються після перезапуску. Коректність бізнес-логіки підтверджено юніт-тестами BLoC-ів та віджет-тестами.'),
];

R.save(R.buildDocument(children), path.join(ROOT, 'reports', 'Звіт_Лабораторна_5.docx'));
