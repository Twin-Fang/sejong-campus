import '../../domain/entities/attachment.dart';
import '../../domain/entities/comment.dart';
import '../../domain/entities/community_notification.dart';
import '../../domain/entities/moderation.dart';
import '../../domain/entities/paged.dart';
import '../../domain/entities/post.dart';

/// 서버의 PagedModel. [pages]는 이 응답이 채운 쪽의 수다.
Paged<T> pagedFromJson<T>(
  Map<String, dynamic> json,
  T Function(Map<String, dynamic> json) item, {
  required int pages,
}) => Paged(
  items: listFromJson(json['content'] as List, item),
  total: json['page']['totalElements'] as int,
  pages: pages,
);

List<T> listFromJson<T>(List<dynamic> rows, T Function(Map<String, dynamic> json) item) => [
  for (final row in rows) item(row as Map<String, dynamic>),
];

Board boardFromJson(Map<String, dynamic> json) => Board(
  id: json['id'] as String,
  name: json['name'] as String,
  description: json['description'] as String,
  writable: json['writable'] as bool,
  space: json['space'] as String?,
  topic: json['topic'] as String?,
);

PostSummary postSummaryFromJson(Map<String, dynamic> json) => PostSummary(
  id: json['id'] as String,
  boardId: json['boardId'] as String,
  boardName: json['boardName'] as String,
  title: json['title'] as String,
  preview: json['preview'] as String,
  author: json['author'] as String,
  likeCount: json['likeCount'] as int,
  commentCount: json['commentCount'] as int,
  fileCount: json['fileCount'] as int,
  imageId: json['imageId'] as String?,
  createdAt: _time(json),
);

Post postFromJson(Map<String, dynamic> json) => Post(
  id: json['id'] as String,
  boardId: json['boardId'] as String,
  boardName: json['boardName'] as String,
  title: json['title'] as String,
  content: json['content'] as String,
  author: json['author'] as String,
  authorProfileId: json['authorProfileId'] as String?,
  authorDisplay: AuthorDisplay.values.byName((json['authorDisplay'] as String).toLowerCase()),
  mine: json['mine'] as bool,
  liked: json['liked'] as bool,
  likeCount: json['likeCount'] as int,
  scrapped: json['scrapped'] as bool? ?? false,
  scrapCount: json['scrapCount'] as int? ?? 0,
  files: listFromJson(json['files'] as List, attachmentFromJson),
  createdAt: _time(json),
);

Attachment attachmentFromJson(Map<String, dynamic> json) => Attachment(
  id: json['id'] as String,
  name: json['originalName'] as String,
  contentType: json['contentType'] as String,
  sizeBytes: (json['sizeBytes'] as num).toInt(),
);

Comment commentFromJson(Map<String, dynamic> json) => Comment(
  id: json['id'] as String,
  author: json['author'] as String? ?? '',
  authorProfileId: json['authorProfileId'] as String?,
  postAuthor: json['postAuthor'] as bool,
  content: json['content'] as String? ?? '',
  deleted: json['deleted'] as bool,
  mine: json['mine'] as bool,
  liked: json['liked'] as bool,
  likeCount: json['likeCount'] as int,
  createdAt: _time(json),
  replies: listFromJson(json['replies'] as List, commentFromJson),
);

MyComment myCommentFromJson(Map<String, dynamic> json) => MyComment(
  id: json['id'] as String,
  postId: json['postId'] as String,
  postTitle: json['postTitle'] as String,
  content: json['content'] as String,
  createdAt: _time(json),
);

CommunityNotification notificationFromJson(Map<String, dynamic> json) => CommunityNotification(
  id: json['id'] as String,
  isReply: json['type'] == 'REPLY',
  postId: json['postId'] as String,
  postTitle: json['postTitle'] as String,
  author: json['author'] as String,
  content: json['content'] as String,
  read: json['read'] as bool,
  createdAt: _time(json),
);

BlockedStudent blockedStudentFromJson(Map<String, dynamic> json) =>
    BlockedStudent(id: json['id'] as String, author: json['author'] as String, createdAt: _time(json));

DateTime _time(Map<String, dynamic> json) => DateTime.parse(json['createdAt'] as String);
