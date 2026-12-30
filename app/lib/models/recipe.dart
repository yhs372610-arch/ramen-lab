class Recipe {
  final int id;
  final String title;
  final String author;
  final String description;
  final int cookingTime;
  final int likes;

  const Recipe({
    required this.id,
    required this.title,
    required this.author,
    required this.description,
    required this.cookingTime,
    this.likes = 0,
  });

  // JSON을 Recipe 객체로 변환
  factory Recipe.fromJson(Map<String, dynamic> json) {
    return Recipe(
      id: json['id'] as int,
      title: json['title'] as String,
      author: json['author'] as String,
      description: json['description'] as String,
      cookingTime: json['cookingTime'] as int,
      likes: json['likes'] as int? ?? 0,
    );
  }
}