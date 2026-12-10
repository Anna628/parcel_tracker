import 'dart:math';

/// Помилка демо-сервісів (наприклад, невірний код підтвердження).
class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Підтвердження номера телефону. Поки немає SMS-шлюзу — демо-режим.
class PhoneApi {
  static const _latency = Duration(milliseconds: 700);

  /// Повертає код, щоб показати його в демо-режимі (замість SMS).
  Future<String> sendCode(String phone) async {
    await Future.delayed(_latency);
    return (1000 + Random().nextInt(9000)).toString();
  }

  /// Демо-режим: підходить будь-який код із 4 цифр.
  Future<void> verify(String phone, String code) async {
    await Future.delayed(_latency);
    if (!RegExp(r'^\d{4}$').hasMatch(code)) throw ApiException('wrong_code');
  }
}

/// Камера та сканер штрихкодів ще не підключені (інтеграція сторонніх бібліотек —
/// у наступних лабораторних), тому повертаємо демо-результати.
class DeviceStubs {
  /// Імітує фото з камери — повертає асет-заглушку.
  static Future<String> takePhoto() async {
    await Future.delayed(const Duration(milliseconds: 600));
    return 'assets/images/box.png';
  }

  /// Імітує сканування штрихкоду — повертає випадковий трек-номер.
  static Future<String> scanBarcode() async {
    await Future.delayed(const Duration(milliseconds: 1500));
    final r = Random();
    return '2045${List.generate(10, (_) => r.nextInt(10)).join()}';
  }
}
