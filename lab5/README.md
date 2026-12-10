# ParcelTrack — лабораторна робота №5

Окрема програма (окремий Flutter-проєкт) на основі застосунку з лабораторних №3–4,
що лежить у корені репозиторію. Код лаб 3–4 не змінювався.

**Тема:** робота з локальними даними та керування станом.

## Що зроблено

- **BLoC (flutter_bloc)** замість власного `ChangeNotifier`:
  - `AuthBloc` — сеанс користувача; `LoginBloc`, `SignUpBloc` — вхід і реєстрація;
  - `ProfileBloc` — завантаження та редагування профілю (ім'я, телефон, фото);
  - `ParcelsBloc` — список посилок, пошук, фільтри, сортування, архів, видалення;
  - `CreateParcelBloc`, `UpdateParcelBloc` — створення та редагування посилки;
  - `SettingsCubit`, `ChangePasswordCubit` — налаштування і зміна пароля.
- **Repository-патерн:** `ParcelsRepository` (реалізація `InMemoryParcelsRepository`
  з «захардкодженими» даними), `ProfileRepository`, `AuthRepository` (Firebase Auth).
- **SharedPreferences** (`LocalStorage`): «Запам'ятати мене», мова, тема, сповіщення,
  телефон та ім'я користувача.
- **Нові екрани:** редагування посилки, редагування профілю, вибір сортування.
- Список посилок — `CustomScrollView` зі слiверами (`SliverList.list`, `SliverList.separated`).

## Структура

```
lib/
├── bloc/        BLoC-и та Cubit-и (події, стани, логіка)
├── l10n/        рядки UA/EN
├── models/      Parcel, ParcelDraft, AppUser
├── screens/     екрани
├── services/    репозиторії, локальне сховище, демо-сервіси
├── theme/       кольори та тема
└── widgets/     спільні віджети та діалоги
test/                 юніт-тести BLoC-ів і віджет-тести
test_screenshots/     генерація скриншотів для звіту → screenshots/
```

## Запуск

```powershell
cd lab5
.\run_android.ps1
```

Тести та скриншоти:

```powershell
flutter test
flutter test test_screenshots/screenshots_test.dart
```
