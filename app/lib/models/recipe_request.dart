class RecipeRequest {
  final String title;
  final String author;
  final String description;
  final int cookingTime;

  const RecipeRequest({
    required this.title,
    required this.author,
    required this.description,
    required this.cookingTime,
  });

  // 서버에 보낼 데이터 변환
  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'author': author,
      'description': description,
      'cookingTime': cookingTime,
    };
  }
}