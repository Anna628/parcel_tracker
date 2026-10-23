import 'package:flutter/widgets.dart';

import '../models/parcel.dart';
import '../state/app_state.dart';

/// Прості рядки інтерфейсу англійською та українською.
class S {
  const S(this.lang);
  final AppLanguage lang;

  static S of(BuildContext context) => S(AppScope.of(context).language);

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
  String get stubCamera => _t('Demo mode: camera is not connected yet',
      'Демо-режим: камера ще не підключена');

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
}

