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

  /// HTTPS-посилання на фото профілю (Firebase Auth photoURL).
  final String? photoUrl;

  /// false — користувач входить лише через Google, пароля в нього немає.
  final bool hasPassword;

  /// Документ users/{uid} у Cloud Firestore.
  Map<String, dynamic> toFirestore() => {'fullName': fullName, 'email': email, 'phone': phone, 'photoUrl': photoUrl};

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  AppUser copyWith({String? fullName, String? phone, String? Function()? photoUrl}) => AppUser(
    uid: uid,
    fullName: fullName ?? this.fullName,
    email: email,
    phone: phone ?? this.phone,
    photoUrl: photoUrl != null ? photoUrl() : this.photoUrl,
    hasPassword: hasPassword,
  );

  /// «anna.kovalchuk@gmail.com» → «Anna Kovalchuk».
  static String nameFromEmail(String email) {
    final local = email.split('@').first.replaceAll(RegExp(r'[._-]+'), ' ').trim();
    if (local.isEmpty) return 'User';
    return local.split(' ').where((w) => w.isNotEmpty).map((w) => w[0].toUpperCase() + w.substring(1)).join(' ');
  }
}
