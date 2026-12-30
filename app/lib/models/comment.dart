class Comment {
  final int id;
  final int memberId;
  final String author;
  final String content;

  const Comment(this.id, this.memberId, this.author, this.content);

  factory Comment.fromJson(Map<String, dynamic> json) {
    return Comment(
      json['id'],
      json['memberId'],
      json['author'],
      json['content'],
    );
  }
}
