import 'package:flutter/widgets.dart';

import '../models/parcel.dart';
import '../services/auth_repository.dart';
import '../state/settings_model.dart';

/// Прості рядки інтерфейсу англійською та українською.
class S {
  const S(this.lang);
  final AppLanguage lang;

  static S of(BuildContext context) => S(LanguageScope.of(context));

  bool get _uk => lang == AppLanguage.uk;
  String _t(String en, String uk) => _uk ? uk : en;

  // Auth
  String get login => _t('Login', 'Вхід');
  String get loginButton => _t('Login', 'Увійти');
  String get loginSubtitle => _t('Please login to your account', 'Увійдіть у свій акаунт');
  String get signUp => _t('Sign Up', 'Реєстрація');
  String get signUpButton => _t('Sign Up', 'Зареєструватися');
  String get signUpSubtitle => _t('Create your account to continue', 'Створіть акаунт, щоб продовжити');
  String get fullName => _t('Full Name', "Повне ім'я");
  String get email => _t('E-mail Address', 'Електронна пошта');
  String get password => _t('Password', 'Пароль');
  String get confirmPassword => _t('Confirm Password', 'Підтвердіть пароль');
  String get rememberMe => _t('Remember me', "Запам'ятати мене");
  String get forgotPassword => _t('Forgot password?', 'Забули пароль?');
  String get or => _t('Or', 'Або');
  String get continueWithGoogle => _t('Continue with Google', 'Продовжити з Google');
  String get noAccount => _t('Don’t have account?', 'Немає акаунту?');
  String get signUpLink => _t('Sign up', 'Зареєструватися');
  String get haveAccount => _t('Already have an account?', 'Вже маєте акаунт?');
  String get logInLink => _t('Log in', 'Увійти');
  String get resetSent => _t('Password reset link has been sent to your e-mail',
      'Посилання для скидання пароля надіслано на пошту');
  String get enterEmailFirst => _t('Enter your e-mail first', 'Спочатку введіть пошту');

  // Validation
  String get required => _t('Required field', "Обов'язкове поле");
  String get invalidEmail => _t('Enter a valid e-mail', 'Введіть коректну пошту');
  String get shortPassword => _t('At least 6 characters', 'Щонайменше 6 символів');
  String get passwordsMismatch => _t('Passwords do not match', 'Паролі не збігаються');
  String get wrongCredentials => _t('Wrong e-mail or password', 'Невірна пошта або пароль');
  String get wrongCode => _t('Wrong code', 'Невірний код');

  // Parcels list
  String get myParcels => _t('My Parcels', 'Мої посилки');
  String get searchHint => _t('Search by tracking number', 'Пошук за номером');
  String get filterAll => _t('All', 'Усі');
  String get filterInTransit => _t('In transit', 'У дорозі');
  String get filterDelivered => _t('Delivered', 'Доставлено');
  String get filterArchive => _t('Archive', 'Архів');
  String get trackingNumberLabel => _t('Tracking number', 'Номер відстеження');
  String get emptyParcels => _t('No parcels here yet', 'Тут поки немає посилок');
  String get boxes => _t('Boxes', 'Посилки');
  String get profile => _t('Profile', 'Профіль');

  String updatedAgo(DateTime time, {bool short = false}) {
    final d = DateTime.now().difference(time);
    final String value;
    if (d.inMinutes < 1) {
      return _t('updated just now', 'оновлено щойно');
    } else if (d.inHours < 1) {
      value = _t('${d.inMinutes} min', '${d.inMinutes} хв');
    } else if (d.inDays < 1) {
      value = short ? _t('${d.inHours}h', '${d.inHours} год') : _t('${d.inHours} h', '${d.inHours} год');
    } else {
      value = _t('${d.inDays} d', '${d.inDays} дн');
    }
    return short
        ? _t('Last updated $value ago', 'Оновлено $value тому')
        : _t('updated $value ago', 'оновлено $value тому');
  }

  String status(ParcelStatus s) => switch (s) {
        ParcelStatus.accepted => _t('Accepted', 'Прийнято'),
        ParcelStatus.inTransit => _t('In transit', 'У дорозі'),
        ParcelStatus.readyForPickup => _t('Ready for pickup', 'У відділенні'),
        ParcelStatus.delivered => _t('Delivered', 'Доставлено'),
      };

  String carrier(Carrier c) => c.title;

  // Add parcel
  String get addNewParcel => _t('Add New Parcel', 'Нова посилка');
  String get parcelName => _t('Parcel Name', 'Назва посилки');
  String get parcelNameHint => _t('e.g. Birthday gift', 'напр. Подарунок на ДН');
  String get trackingNumber => _t('Tracking Number', 'Номер відстеження');
  String get trackingNumberHint => _t('Enter tracking number', 'Введіть номер відстеження');
  String get carrierLabel => _t('Carrier', 'Перевізник');
  String get selectCarrier => _t('Select carrier', 'Оберіть перевізника');
  String get notes => _t('Notes (optional)', "Нотатки (необов'язково)");
  String get notesHint => _t('Add a note about this parcel', 'Додайте нотатку до посилки');
  String get addPhoto => _t('Add Photo', 'Додати фото');
  String get photoAdded => _t('Photo added', 'Фото додано');
  String get addParcel => _t('Add Parcel', 'Додати посилку');
  String get scanTracking => _t('Scan Tracking Number', 'Сканувати номер');
  String get scanning => _t('Scanning…', 'Сканування…');
  String get parcelAdded => _t('Parcel added', 'Посилку додано');
  String get stubCamera => _t('Demo mode: barcode scanner is not connected yet',
      'Демо-режим: сканер штрихкодів ще не підключено');

  // Details
  String get parcelDetails => _t('Parcel Details', 'Деталі посилки');
  String get estimatedDelivery => _t('Estimated Delivery', 'Орієнтовна доставка');
  String get fromTo => _t('From → To', 'Звідки → Куди');
  String get unknown => _t('Unknown', 'Невідомо');
  String get deliveryStatus => _t('Delivery status', 'Статус доставки');
  String get copyTracking => _t('Copy Tracking\nNumber', 'Копіювати\nномер');
  String get copied => _t('Tracking number copied', 'Номер скопійовано');
  String get share => _t('Share', 'Поділитися');
  String get checkOutPhoto => _t('Check out photo', 'Переглянути фото');
  String get noPhoto => _t('No photo for this parcel', 'Для цієї посилки немає фото');
  String get deleteParcel => _t('Delete Parcel', 'Видалити посилку');
  String get deleteConfirm => _t('Delete this parcel?', 'Видалити цю посилку?');
  String get deleteConfirmBody =>
      _t('It will be removed from your list.', 'Її буде прибрано зі списку.');
  String get cancel => _t('Cancel', 'Скасувати');
  String get delete => _t('Delete', 'Видалити');
  String get archive => _t('Move to archive', 'В архів');
  String get unarchive => _t('Restore from archive', 'Повернути з архіву');
  String get notesTitle => _t('Notes', 'Нотатки');
  String shareText(Parcel p) => _t(
        'Track my parcel ${p.carrier.title}: ${p.trackingNumber}',
        'Відстежуй мою посилку ${p.carrier.title}: ${p.trackingNumber}',
      );
  String get shareStub => _t('Demo mode: share text copied to clipboard',
      'Демо-режим: текст для поширення скопійовано');

  String date(DateTime d) {
    const en = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const uk = ['січ', 'лют', 'бер', 'квіт', 'трав', 'черв', 'лип', 'серп', 'вер', 'жовт', 'лист', 'груд'];
    return _uk ? '${d.day} ${uk[d.month - 1]} ${d.year}' : '${en[d.month - 1]} ${d.day}, ${d.year}';
  }

  // Profile
  String get account => _t('Account', 'Акаунт');
  String get settings => _t('Settings', 'Налаштування');
  String get myPhone => _t('My phone number', 'Мій номер телефону');
  String get changePhoneNumber => _t('Change phone number', 'Змінити номер телефону');
  String get interfaceLanguage => _t('Interface language', 'Мова інтерфейсу');
  String get languageName => _t('English', 'Українська');
  String get statusNotifications => _t('Status Notifications', 'Сповіщення про статуси');
  String get darkTheme => _t('Dark theme', 'Темна тема');
  String get logOut => _t('Log out', 'Вийти з акаунту');
  String get logOutConfirm => _t('Log out of your account?', 'Вийти з акаунту?');

  // Вікно підтвердження
  String get areYouSure => _t('Are you sure', 'Ви впевнені,');
  String get logOutQuestion => _t('you want to log out?', 'що хочете вийти?');
  String get deleteQuestion => _t('you want to delete?', 'що хочете видалити?');
  String get notSure => _t('Not Sure', 'Ні');
  String get logOutShort => _t('Log out', 'Вийти');

  // Phone
  String get phoneNumber => _t('Phone Number', 'Номер телефону');
  String get yourPhoneNumber => _t('Your Phone Number', 'Ваш номер телефону');
  String get changeNumber => _t('Change number', 'Змінити номер');
  String get noPhone => _t('Not added yet', 'Ще не додано');
  String get currentNumber => _t('Current Number', 'Поточний номер');
  String get newNumber => _t('New Number', 'Новий номер');
  String get sendCode => _t('SEND CODE', 'НАДІСЛАТИ КОД');
  String get stepTwo => _t('Step 2 of 2 · approval', 'Крок 2 з 2 · підтвердження');
  String codeSentTo(String phone) => _t('Code has been sent to $phone', 'Код надіслано на $phone');
  String resendIn(String t) => _t('Resend Code ($t)', 'Надіслати код повторно ($t)');
  String get resend => _t('Resend Code', 'Надіслати код повторно');
  String get confirmPhone => _t('CONFIRM PHONE NUMBER', 'ПІДТВЕРДИТИ НОМЕР');
  String get confirmHint => _t('The button becomes active after entering 4 digits',
      'Кнопка активна після введення 4 цифр');
  String demoCode(String code) => _t('Demo mode: your code is $code', 'Демо-режим: ваш код $code');
  String get phoneUpdated => _t('Phone number updated', 'Номер телефону оновлено');
  String get invalidPhone => _t('Enter the full number', 'Введіть повний номер');

  // Помилки Firebase Auth
  String authError(AuthError e) => switch (e) {
        AuthError.invalidCredentials =>
          _t('Could not sign in. Check your e-mail and password', 'Не вдалося увійти. Перевірте email і пароль'),
        AuthError.emailInUse =>
          _t('An account with this e-mail already exists', 'Акаунт із такою поштою вже існує'),
        AuthError.invalidEmail => _t('Enter a valid e-mail', 'Введіть коректну пошту'),
        AuthError.weakPassword =>
          _t('Password is too weak: use at least 6 characters', 'Пароль надто простий: щонайменше 6 символів'),
        AuthError.userDisabled => _t('This account has been disabled', 'Цей акаунт заблоковано'),
        AuthError.tooManyRequests =>
          _t('Too many attempts. Try again later', 'Забагато спроб. Спробуйте пізніше'),
        AuthError.network => _t('No internet connection', "Немає з'єднання з інтернетом"),
        AuthError.requiresRecentLogin =>
          _t('For security, please sign in again and repeat', 'З міркувань безпеки увійдіть знову й повторіть дію'),
        AuthError.wrongCurrentPassword => _t('Current password is incorrect', 'Поточний пароль невірний'),
        AuthError.noPasswordProvider => _t('You signed in with Google, so there is no password to change',
            'Ви увійшли через Google, тож пароля для зміни немає'),
        AuthError.googleCanceled => _t('Google sign-in was cancelled', 'Вхід через Google скасовано'),
        AuthError.operationNotAllowed =>
          _t('This sign-in method is disabled in Firebase', 'Цей спосіб входу вимкнено у Firebase'),
        AuthError.unknown => _t('Something went wrong. Try again', 'Щось пішло не так. Спробуйте ще раз'),
      };
  String get welcomeBack => _t('Signed in successfully', 'Вхід виконано');
  String get accountCreated => _t('Account created', 'Акаунт створено');
  String get signedOut => _t('You have signed out', 'Ви вийшли з акаунту');
  String get nameRequired => _t('Enter your name', "Введіть ім'я");

  // Зміна пароля
  String get changePassword => _t('Change password', 'Змінити пароль');
  String get currentPassword => _t('Current Password', 'Поточний пароль');
  String get newPassword => _t('New Password', 'Новий пароль');
  String get sameAsCurrent =>
      _t('New password must differ from the current one', 'Новий пароль має відрізнятися від поточного');
  String get save => _t('SAVE', 'ЗБЕРЕГТИ');
  String get passwordChanged => _t('Password changed', 'Пароль змінено');
  String get signInAgain => _t('Sign in again', 'Увійти знову');

  // Фото профілю
  String get chooseFromGallery => _t('Choose from gallery', 'Вибрати з галереї');
  String get removePhoto => _t('Remove photo', 'Видалити фото');
  String get photoUpdated => _t('Profile photo updated', 'Фото профілю оновлено');
  String get photoRemoved => _t('Profile photo removed', 'Фото профілю видалено');
  String get imageLoadFailed => _t('Could not load the image', 'Не вдалося завантажити зображення');
  String get takePhoto => _t('Take a photo', 'Зробити фото');
  String get uploadingPhoto => _t('Uploading photo…', 'Завантаження фото…');
  String get editName => _t('Edit name', "Змінити ім'я");
  String get nameUpdated => _t('Name updated', "Ім'я оновлено");

  // Лаби 5–6: редагування, хмара, API перевізника
  String get editParcel => _t('Edit Parcel', 'Редагувати посилку');
  String get saveChanges => _t('Save Changes', 'Зберегти зміни');
  String get parcelUpdated => _t('Parcel updated', 'Посилку оновлено');
  String get changePhoto => _t('Change Photo', 'Змінити фото');
  String get refreshStatus => _t('Refresh status', 'Оновити статус');
  String get statusUpdated => _t('Status updated', 'Статус оновлено');
  String get trackingNotFound =>
      _t('The carrier does not know this number yet', 'Перевізник ще не знає такого номера');
  String get trackingUnsupported => _t('Online tracking is available only for Nova Poshta',
      'Онлайн-відстеження доступне лише для Нової пошти');
  String get trackingNetwork => _t('Carrier service is unavailable. Try later',
      'Сервіс перевізника недоступний. Спробуйте пізніше');
  String get saveFailed => _t('Could not save. Check your connection', "Не вдалося зберегти. Перевірте з'єднання");
  String get loadFailed => _t('Could not load data from the cloud', 'Не вдалося завантажити дані з хмари');
  String get retry => _t('Retry', 'Повторити');
  String get sortNewest => _t('Newest first', 'Спершу нові');
  String get sortOldest => _t('Oldest first', 'Спершу старі');
  String get sortName => _t('By name', 'За назвою');

  // Crashlytics
  String get diagnostics => _t('Diagnostics', 'Діагностика');
  String get sendTestError => _t('Send test error to Crashlytics', 'Надіслати тестову помилку в Crashlytics');
  String get testCrash => _t('Test crash (closes the app)', 'Тестове падіння (закриє застосунок)');
  String get testErrorSent => _t('Test error sent', 'Тестову помилку надіслано');

  // Лабораторна №7: середовища
  String get aboutApp => _t('About this build', 'Про збірку');
  String get environment => _t('Environment', 'Середовище');
  String get analytics => _t('Analytics & Crashlytics', 'Аналітика та Crashlytics');
  String get logging => _t('Debug logging', 'Журнал налагодження');
  String get on => _t('on', 'увімк.');
  String get off => _t('off', 'вимк.');
}
