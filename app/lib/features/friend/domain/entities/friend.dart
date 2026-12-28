import '../../../auth/domain/entities/avatar.dart';

/// 나와의 사이. requested는 내가 보낸 요청, received는 내가 받은 요청이다. 이름은 서버의 FriendRelation과 같다.
enum FriendRelation { none, requested, received, friend }

/// 다른 학생. 전체 학번은 서버가 주지 않는다.
class Friend {
  const Friend({
    required this.memberId,
    required this.name,
    required this.about,
    required this.avatar,
    required this.relation,
  });

  final String memberId;
  final String name;

  /// "컴퓨터공학과 · 23학번".
  final String about;
  final ProfileFace avatar;
  final FriendRelation relation;
}

typedef FriendRequests = ({List<Friend> received, List<Friend> sent});

/// [path]는 QR에 담을 주소로, 웹 주소 뒤에 붙는다.
typedef FriendCode = ({String path, DateTime expiresAt});
