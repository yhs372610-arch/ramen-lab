const recipeApiUrl = 'http://localhost:8080/api';

class Recipe {
  final int id;
  final String title;
  final String author;
  final String description;
  final int cookingTime;
  final int likes;
  final String? imageKey;

  // 교체할 때마다 주소가 달라져 브라우저가 이전 사진을 다시 쓰지 않는다.
  String? get imageUrl => imageKey == null
      ? null
      : '$recipeApiUrl/recipes/$id/image?v=${Uri.encodeQueryComponent(imageKey!)}';

  // 작성한 회원의 ID
  final int? memberId;

  // 내가 좋아요를 눌렀는지
  final bool likedByMe;

  Recipe({
    required this.id,
    required this.title,
    required this.author,
    required this.description,
    required this.cookingTime,
    required this.likes,
    this.memberId,
    this.imageKey,
    this.likedByMe = false,
  });

  factory Recipe.fromJson(Map<String, dynamic> json) {
    return Recipe(
      id: json['id'],
      title: json['title'],
      author: json['author'],
      description: json['description'],
      cookingTime: json['cookingTime'],
      likes: json['likes'],
      memberId: json['memberId'],
      imageKey: json['imageKey'],
      likedByMe: json['likedByMe'] ?? false,
    );
  }
}
