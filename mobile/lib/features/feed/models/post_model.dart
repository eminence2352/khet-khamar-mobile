class Post {
  final bool isHelpRequest;
  final int id;
  final int userId;
  final String authorName;
  final String? authorAvatarUrl;
  final String content;
  final List<String> images;
  final int likeCount;
  final bool likedByMe;
  final bool savedByMe;
  final int commentCount;
  final DateTime createdAt;

  Post({
    this.isHelpRequest = false,
    required this.id,
    required this.userId,
    required this.authorName,
    this.authorAvatarUrl,
    required this.content,
    required this.images,
    required this.likeCount,
    required this.likedByMe,
    this.savedByMe = false,
    required this.commentCount,
    required this.createdAt,
  });

  factory Post.fromJson(Map<String, dynamic> json) {
    return Post(
      isHelpRequest:
          json['is_help_request'] == true || json['is_help_request'] == 1,
      id: json['id'] as int,
      userId: json['user_id'] as int,
      authorName: json['author_name'] as String,
      authorAvatarUrl: json['author_avatar_url'] as String?,
      content: json['content'] as String,
      images: (json['images'] as List<dynamic>? ?? [])
          .map((e) => e as String)
          .toList(),
      likeCount: json['like_count'] as int,
      likedByMe: json['liked_by_me'] as bool,
      savedByMe: json['saved_by_me'] == true || json['saved_by_me'] == 1,
      commentCount: json['comment_count'] as int,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Post copyWith({
    int? likeCount,
    bool? likedByMe,
    int? commentCount,
    bool? savedByMe,
  }) {
    return Post(
      isHelpRequest: isHelpRequest,
      id: id,
      userId: userId,
      authorName: authorName,
      authorAvatarUrl: authorAvatarUrl,
      content: content,
      images: images,
      likeCount: likeCount ?? this.likeCount,
      likedByMe: likedByMe ?? this.likedByMe,
      savedByMe: savedByMe ?? this.savedByMe,
      commentCount: commentCount ?? this.commentCount,
      createdAt: createdAt,
    );
  }
}
