class ReviewModel {
  final String id;
  final String userId;
  final String providerId;
  final String providerName;
  final int rating;
  final String comment;
  final DateTime createdAt;
  final String userPhotoUrl;
  final String userName;

  ReviewModel({
    required this.id,
    required this.userId,
    required this.providerId,
    required this.providerName,
    required this.rating,
    required this.comment,
    required this.createdAt,
    required this.userPhotoUrl,
    required this.userName,
  });

  factory ReviewModel.fromFirestore(
    Map<String, dynamic> data,
    String id,
  ) {
    return ReviewModel(
      id: id,
      userId: data['userId'] ?? '',
      providerId: data['providerId'] ?? '',
      providerName: data['providerName'] ?? '',
      rating: data['rating'] ?? 5,
      comment: data['comment'] ?? '',
      createdAt: (data['createdAt'] as dynamic)?.toDate() ?? DateTime.now(),
      userPhotoUrl: data['userPhotoUrl'] ?? '',
      userName: data['userName'] ?? 'User',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'providerId': providerId,
      'providerName': providerName,
      'rating': rating,
      'comment': comment,
      'createdAt': createdAt,
      'userPhotoUrl': userPhotoUrl,
      'userName': userName,
    };
  }
}
