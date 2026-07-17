class AppUser {
  final int id;
  final String name;
  final String phone;
  final String? avatarUrl;
  final bool admin;
  final bool ownerVerified;

  AppUser({
    required this.id,
    required this.name,
    required this.phone,
    this.avatarUrl,
    required this.admin,
    this.ownerVerified = false,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: json['id'] as int,
    name: json['name'] as String,
    phone: json['phone'] as String,
    avatarUrl: json['avatarUrl'] as String?,
    admin: json['admin'] as bool? ?? false,
    ownerVerified: json['ownerVerified'] as bool? ?? false,
  );
}
