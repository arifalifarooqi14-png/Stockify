class User {
  final int? id;
  final String fullName;
  final String email;
  final String password;
  final String createdAt;

  User({
    this.id,
    required this.fullName,
    required this.email,
    required this.password,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'fullName': fullName,
      'email': email,
      'password': password,
      'createdAt': createdAt,
    };
  }

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'],
      fullName: map['fullName'],
      email: map['email'],
      password: map['password'],
      createdAt: map['createdAt'],
    );
  }
}
