import 'attachment.dart';

/// 글이나 댓글에 이름을 얼마나 보여 주는지.
enum AuthorDisplay { anonymous, partial, full }

// 글쓰기와 고치기를 따로 만든 화면에서 하는 게시판. 웹의 BOARD_HOMES와 같은 값이다
const marketBoardId = '5e1f0a3c-7b24-4c1d-9a60-181000000001';
const gatherBoardId = '5e1f0a3c-7b24-4c1d-9a60-987000000001';
const labBoardId = '5e1f0a3c-7b24-4c1d-9a60-174000000001';

// 서버의 BoardSpace 값
const universitySpace = 'UNIVERSITY';
const graduateSpace = 'GRADUATE';
const freshmanSpace = 'FRESHMAN';

bool hasOwnForm(String? boardId) => const {marketBoardId, gatherBoardId, labBoardId}.contains(boardId);

/// 첫 화면에 따로 모아 보이는 글이라 인기 글과 새 글에서는 뺀다.
bool hasOwnPart(String boardId) => boardId == marketBoardId || boardId == gatherBoardId;

class Board {
  const Board({
    required this.id,
    required this.name,
    required this.description,
    required this.writable,
    required this.space,
    required String? topic,
  }) : topic = topic ?? name;

  final String id;
  final String name;
  final String description;

  /// 내가 글을 쓸 수 있다. 신입생 게시판은 그해에 입학한 학번만 쓴다.
  final bool writable;

  /// 서버의 BoardSpace 값. 공간을 정하지 않은 게시판은 null이다.
  final String? space;

  /// 공간 안에서 보일 짧은 이름. 전체 이름이 '대학원 자유'면 '자유'다.
  final String topic;
}

/// 목록의 글 한 줄. [author]는 서버가 가려서 보낸 이름이고, 누구인지 알 수 있는 값은 오지 않는다.
class PostSummary {
  const PostSummary({
    required this.id,
    required this.boardId,
    required this.boardName,
    required this.title,
    required this.preview,
    required this.author,
    required this.likeCount,
    required this.commentCount,
    required this.fileCount,
    required this.imageId,
    required this.createdAt,
  });

  final String id;
  final String boardId;
  final String boardName;
  final String title;
  final String preview;
  final String author;
  final int likeCount;
  final int commentCount;
  final int fileCount;

  /// 붙인 파일 가운데 첫 사진.
  final String? imageId;
  final DateTime createdAt;
}

class Post {
  const Post({
    required this.id,
    required this.boardId,
    required this.boardName,
    required this.title,
    required this.content,
    required this.author,
    required this.authorProfileId,
    required this.authorDisplay,
    required this.mine,
    required this.liked,
    required this.likeCount,
    required this.scrapped,
    required this.scrapCount,
    required this.files,
    required this.createdAt,
  });

  final String id;
  final String boardId;
  final String boardName;
  final String title;
  final String content;
  final String author;

  /// 이름을 공개하고 쓴 학생이 프로필도 공개했을 때만 있다.
  final String? authorProfileId;
  final AuthorDisplay authorDisplay;
  final bool mine;
  final bool liked;
  final int likeCount;
  final bool scrapped;
  final int scrapCount;
  final List<Attachment> files;
  final DateTime createdAt;
}

/// 글쓰기 화면에서 적은 것.
typedef PostDraft = ({String boardId, String title, String content, List<String> fileIds});
