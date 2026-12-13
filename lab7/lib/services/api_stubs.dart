import 'dart:math';

/// ЗАГЛУШКИ.
///
/// Посилки й профіль уже зберігаються у Cloud Firestore (див. lib/repositories).
/// Тут лишилося те, що потребує платних чи серверних сервісів:
/// SMS-підтвердження номера та сканер штрихкодів.

const _latency = Duration(milliseconds: 700);

class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class PhoneApi {
  String? _pendingCode;

  /// Повертає код, щоб показати його в демо-режимі (замість SMS).
  // TODO(backend): SMS через Firebase Phone Auth — потребує тарифу Blaze.
  Future<String> sendCode(String phone) async {
    await Future.delayed(_latency);
    _pendingCode = (1000 + Random().nextInt(9000)).toString();
    return _pendingCode!;
  }

  /// Демо-режим: підходить будь-який код із 4 цифр.
  Future<void> verify(String phone, String code) async {
    await Future.delayed(_latency);
    if (!RegExp(r'^\d{4}$').hasMatch(code)) throw ApiException('wrong_code');
    _pendingCode = null;
  }
}

/// TODO(native): підключити mobile_scanner.
class DeviceStubs {
  /// Імітує сканування штрихкоду — повертає випадковий трек-номер.
  static Future<String> scanBarcode() async {
    await Future.delayed(const Duration(milliseconds: 1500));
    final r = Random();
    return '2045${List.generate(10, (_) => r.nextInt(10)).join()}';
  }
}
