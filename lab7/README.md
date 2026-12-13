# ParcelTrack — лабораторна робота №7

Окрема програма: копія застосунку ParcelTrack з лабораторних №5–6 (Provider, Firestore, Storage,
API Нової Пошти; гілка `labs-5-6`), до якої додано середовища dev/prod і CI/CD.

**Тема:** налаштування середовищ та CI/CD для тестування та розгортання застосунку.

## Конфігурації dev / prod

| Параметр | dev | prod |
|---|---|---|
| Android flavor | `dev` | `prod` |
| Назва застосунку | ParcelTrack Dev | ParcelTrack |
| versionName | `1.0.0-dev` | `1.0.0` |
| Конфігураційний файл | `env/dev.json` | `env/prod.json` |
| Стрічка «DEV» у куті екрана | так | ні |
| Журнал змін моделей стану (Provider) у консолі | так | ні |
| Firebase Analytics та Crashlytics | вимкнено | увімкнено |

- Android Product Flavors — у [android/app/build.gradle.kts](android/app/build.gradle.kts).
- Параметри для Dart-коду читає [lib/config/app_config.dart](lib/config/app_config.dart)
  (`String.fromEnvironment` / `bool.fromEnvironment`).
- Обидві конфігурації працюють з одним Firebase-проєктом і тим самим applicationId,
  тому на пристрої одна замінює іншу.

## Запуск в емуляторі

```powershell
cd lab7
.\run_emulator.ps1              # dev
.\run_emulator.ps1 -Flavor prod # prod
```

Скрипт сам запускає емулятор `Pixel_7` (якщо жоден пристрій не підключено), чекає
завантаження Android і виконує `flutter run`. Інший AVD: `-Avd Pixel_7_API33`.

Те саме вручну:

```powershell
flutter run --flavor dev --dart-define-from-file=env/dev.json
flutter run --flavor prod --dart-define-from-file=env/prod.json
```

У VS Code — конфігурації «ParcelTrack DEV / PROD» у `.vscode/launch.json`.

## CI/CD (GitHub Actions → Firebase App Distribution)

Workflow: [`.github/workflows/lab7-android.yml`](../.github/workflows/lab7-android.yml).

1. checkout → Java 17 → Flutter 3.47.5 → `flutter pub get`;
2. `flutter analyze`, `flutter test --dart-define-from-file=env/dev.json`;
3. `flutter build apk --release --flavor dev --dart-define-from-file=env/dev.json`;
4. APK зберігається як артефакт збірки;
5. APK надсилається тестувальникам у Firebase App Distribution.

Запускається на push / pull request зі змінами в `lab7/` (конфігурація dev) або вручну
з вибором dev / prod. Для доставки потрібен секрет `FIREBASE_SERVICE_ACCOUNT`
(JSON-ключ сервісного акаунта з роллю «Firebase App Distribution Admin»).

### Налаштування доставки

- Google Cloud: сервісний акаунт `github-app-distribution` з роллю «Firebase App Distribution Admin».
- GitHub → Settings → Secrets and variables → Actions: секрет `FIREBASE_SERVICE_ACCOUNT` (JSON-ключ цього акаунта).
- Firebase Console → App Distribution: група тестувальників `testers`.
