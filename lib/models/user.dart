class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.role,
    this.status,
    this.points = 0,
    this.photoProfile,
  });

  final int id;
  final String name;
  final String email;
  final String? role;
  final String? status;
  final int points;
  final String? photoProfile;

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: _toInt(json['id']),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: json['role']?.toString(),
      status: json['status']?.toString(),
      points: _toInt(json['poin']),
      photoProfile: json['foto_profile']?.toString(),
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
