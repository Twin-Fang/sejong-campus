import '../../../auth/domain/entities/avatar.dart';
import 'admin.dart';

/// 세종캠퍼스 이름으로 학생 한 명과 말하는 방.
class SupportRoom {
  const SupportRoom({
    required this.memberId,
    required this.studentId,
    required this.name,
    required this.about,
    required this.face,
    required this.hasLeft,
    required this.unreadCount,
    required this.lastMessage,
    required this.isLastOfficial,
    this.lastAt,
  });

  final String memberId;
  final String studentId;
  final String name;

  /// 학번, 학과와 학년.
  final String about;
  final ProfileFace face;

  /// 학생이 방에서 나갔다. 메시지를 보내면 다시 들어온다.
  final bool hasLeft;
  final int unreadCount;

  /// 마지막 메시지의 글. 사진이나 파일만 보냈으면 비어 있다.
  final String lastMessage;
  final bool isLastOfficial;

  /// 아직 보낸 적이 없으면 null이다.
  final DateTime? lastAt;
}

/// 방의 메시지 하나. [by]는 세종캠퍼스 이름으로 보낸 관리자이고, 학생이 보냈으면 null이다.
typedef SupportMessage = ({
  String id,
  int seq,
  String text,
  String? by,
  bool isNote,
  bool isHidden,
  DateTime at,
  List<AdminFile> files,
  String? emoticonUrl,
});

/// 번호가 작은 것부터다. [hasMore]면 이보다 앞의 대화가 더 있다.
typedef SupportPage = ({List<SupportMessage> messages, bool hasMore});
