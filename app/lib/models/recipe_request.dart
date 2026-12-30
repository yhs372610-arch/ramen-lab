import 'dart:typed_data';

class RecipeRequest {
  final String title;
  final String description;
  final int cookingTime;

  // 사진은 레시피 JSON에 포함하지 않고 글 저장 후 별도로 보낸다.
  final Uint8List? photo;
  final bool removePhoto;

  const RecipeRequest({
    required this.title,
    required this.description,
    required this.cookingTime,
    this.photo,
    this.removePhoto = false,
  });

  // 서버에 보낼 데이터 변환
  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'cookingTime': cookingTime,
    };
  }
}
