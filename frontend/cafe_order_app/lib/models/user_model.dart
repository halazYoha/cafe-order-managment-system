class UserModel {
  const UserModel({
    required this.id,
    required this.fullName,
    required this.username,
    required this.role,
    required this.active,
    required this.createdAt,
  });

  final int id;
  final String fullName;
  final String username;
  final String role;
  final bool active;
  final DateTime createdAt;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as int,
      fullName: json['fullName'] as String,
      username: json['username'] as String,
      role: json['role'] as String,
      active: json['active'] as bool,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'fullName': fullName,
        'username': username,
        'role': role,
        'active': active,
        'createdAt': createdAt.toIso8601String(),
      };

  UserModel copyWith({
    int? id,
    String? fullName,
    String? username,
    String? role,
    bool? active,
    DateTime? createdAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      role: role ?? this.role,
      active: active ?? this.active,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
