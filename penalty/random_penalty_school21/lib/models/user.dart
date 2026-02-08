class User {
  final String id;
  final String nickname;
  final String? gender;

  User({required this.id, required this.nickname, this.gender});

  Map<String, dynamic> toMap() {
    return {'id': id, 'nickname': nickname, 'gender': gender};
  }

  factory User.fromMap(Map<String, dynamic> m) {
    return User(
      id: m['id'].toString(),
      nickname: m['nickname'].toString(),
      gender: m['gender'] as String?,
    );
  }
}
