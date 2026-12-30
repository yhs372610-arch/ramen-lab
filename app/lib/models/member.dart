class Member {
  final int id;
  final String username;
  final String nickname;

  Member({
    required this.id,
    required this.username,
    required this.nickname,
  });

  factory Member.fromJson(Map<String, dynamic> json) {
    return Member(
      id: json['id'],
      username: json['username'],
      nickname: json['nickname'],
    );
  }
}