class AppUser {
  const AppUser({required this.fullName, required this.email, this.phone});

  final String fullName;
  final String email;
  final String? phone;

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  AppUser copyWith({String? phone}) =>
      AppUser(fullName: fullName, email: email, phone: phone ?? this.phone);
}
