/// Користувач застосунку: дані з Firebase Auth + профіль із Firestore.
class AppUser {
  const AppUser({
    required this.fullName,
    required this.email,
    this.uid = '',
    this.phone,
    this.photoUrl,
    this.hasPassword = true,
  });

  final String uid;
  final String fullName;
  final String email;
  final String? phone;

  /// Фото профілю: посилання на файл у Firebase Storage або photoURL
  /// з Firebase Auth (наприклад, фото Google-акаунта).
  final String? photoUrl;

  /// false — користувач входить лише через Google, пароля в нього немає.
  final bool hasPassword;

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  AppUser copyWith({String? fullName, String? phone, String? photoUrl, bool clearPhoto = false}) => AppUser(
        uid: uid,
        fullName: fullName ?? this.fullName,
        email: email,
        phone: phone ?? this.phone,
        photoUrl: clearPhoto ? null : (photoUrl ?? this.photoUrl),
        hasPassword: hasPassword,
      );

  /// «anna.kovalchuk@gmail.com» → «Anna Kovalchuk».
  static String nameFromEmail(String email) {
    final local = email.split('@').first.replaceAll(RegExp(r'[._-]+'), ' ').trim();
    if (local.isEmpty) return 'User';
    return local
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1))
        .join(' ');
  }
}

/// Документ users/{uid} у Firestore.
class UserProfile {
  const UserProfile({this.fullName, this.phone, this.photoUrl, this.photoRemoved = false});

  final String? fullName;
  final String? phone;
  final String? photoUrl;

  /// Користувач прибрав фото — не показуємо й фото з Google-акаунта.
  final bool photoRemoved;

  factory UserProfile.fromMap(Map<String, dynamic> map) => UserProfile(
        fullName: map['fullName'] as String?,
        phone: map['phone'] as String?,
        photoUrl: map['photoUrl'] as String?,
        photoRemoved: map['photoRemoved'] as bool? ?? false,
      );

  Map<String, dynamic> toMap() => {
        'fullName': fullName,
        'phone': phone,
        'photoUrl': photoUrl,
        'photoRemoved': photoRemoved,
      };
}
