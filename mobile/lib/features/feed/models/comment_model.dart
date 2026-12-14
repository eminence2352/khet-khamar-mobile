class Comment {
  final int id;
  final int postId;
  final int userId;
  final String authorName;
  final String? authorAvatarUrl;
  final String content;
  final int? parentCommentId;
  final DateTime createdAt;

  Comment({
    required this.id,
    required this.postId,
    required this.userId,
    required this.authorName,
    this.authorAvatarUrl,
    required this.content,
    required this.parentCommentId,
    required this.createdAt,
  });

  factory Comment.fromJson(Map<String, dynamic> json) {
    return Comment(
      id: json['id'] as int,
      postId: json['post_id'] as int,
      userId: json['user_id'] as int,
      authorName: json['author_name'] as String,
      authorAvatarUrl: json['author_avatar_url'] as String?,
      content: json['content'] as String,
      parentCommentId: json['parent_comment_id'] as int?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
