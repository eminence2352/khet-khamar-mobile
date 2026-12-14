import '../../../core/network/http_client.dart';
import '../../../core/utils/mime_detector.dart';
import '../models/post_model.dart';
import '../models/comment_model.dart';

class FeedPage {
  final List<Post> posts;
  final bool hasMore;
  FeedPage({required this.posts, required this.hasMore});
}

class LikeResult {
  final bool liked;
  final int likeCount;
  LikeResult({required this.liked, required this.likeCount});
}

class PostApi {
  final ApiClient _client;

  PostApi(this._client);

  Future<FeedPage> getFeed(int page, {int? userId}) async {
    final query = userId != null
        ? '/posts?page=$page&userId=$userId'
        : '/posts?page=$page';
    final response = await _client.get(query) as Map<String, dynamic>;
    final posts = (response['posts'] as List<dynamic>)
        .map((e) => Post.fromJson(e as Map<String, dynamic>))
        .toList();
    return FeedPage(posts: posts, hasMore: response['hasMore'] as bool);
  }

  Future<LikeResult> toggleLike(int postId) async {
    final response =
        await _client.post('/posts/$postId/like', {}) as Map<String, dynamic>;
    return LikeResult(
      liked: response['liked'] as bool,
      likeCount: response['likeCount'] as int,
    );
  }

  /// Uploads an image file and returns the URL to store on a post.
  /// [mimeType] should come from XFile.mimeType where available, but that
  /// can be null for some files (e.g. certain Android Downloads-folder
  /// files) — when it is, this falls back to detecting the type directly
  /// from the file's byte signature via detectImageMimeType.
  Future<String> uploadImage(String filePath, {String? mimeType}) async {
    final effectiveMimeType = mimeType ?? await detectImageMimeType(filePath);

    final response = await _client.postMultipart(
      '/uploads',
      'image',
      filePath,
      contentType: effectiveMimeType,
    ) as Map<String, dynamic>;
    return response['url'] as String;
  }

  Future<Post> createPost(
    String content, {
    List<String>? images,
    bool isHelpRequest = false,
  }) async {
    final body = <String, dynamic>{
      'content': content,
      'is_help_request': isHelpRequest,
    };
    if (images != null && images.isNotEmpty) {
      body['images'] = images;
    }
    final response = await _client.post('/posts', body) as Map<String, dynamic>;
    return Post.fromJson(response);
  }

  Future<List<Comment>> fetchComments(int postId) async {
    final response =
        await _client.get('/posts/$postId/comments') as Map<String, dynamic>;
    return (response['comments'] as List<dynamic>)
        .map((e) => Comment.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Comment> addComment(
    int postId,
    String content, {
    int? parentCommentId,
  }) async {
    final body = <String, dynamic>{'content': content};
    if (parentCommentId != null) {
      body['parent_comment_id'] = parentCommentId;
    }
    final response = await _client.post(
      '/posts/$postId/comments',
      body,
    ) as Map<String, dynamic>;
    return Comment.fromJson(response);
  }
}
