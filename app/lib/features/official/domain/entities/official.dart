import '../../../auth/domain/entities/avatar.dart';

/// 내가 맡은 공식 계정. [open]이 거짓이면 멈췄거나 지워서 그 이름으로 올릴 수 없다.
class OfficialAccount {
  const OfficialAccount({
    required this.id,
    required this.isClub,
    required this.name,
    required this.logoUrl,
    required this.role,
    required this.open,
    required this.deleted,
  });

  final String id;

  /// 동아리면 운영진과 로고와 소개를 동아리 화면에서 바꾼다.
  final bool isClub;
  final String name;
  final String? logoUrl;

  /// 화면에 그대로 보이는 역할의 이름.
  final String role;
  final bool open;

  /// 멈춘 것이 아니라 지운 계정인지.
  final bool deleted;
}

/// 단체의 프로필.
class OfficialProfile {
  const OfficialProfile({
    required this.id,
    required this.isClub,
    required this.kind,
    required this.name,
    required this.introduction,
    required this.logoUrl,
    required this.followerCount,
    required this.postCount,
    required this.following,
    required this.notified,
    required this.role,
    required this.leader,
    required this.open,
    required this.deleted,
    required this.stopReason,
    required this.hasStory,
    required this.storySeen,
  });

  final String id;
  final bool isClub;

  /// "학생회", "동아리"처럼 화면에 그대로 보이는 종류.
  final String kind;
  final String name;
  final String introduction;
  final String? logoUrl;
  final int followerCount;
  final int postCount;
  final bool following;

  /// 새 글 알림. 팔로우와 따로 켠다.
  final bool notified;

  /// 내가 맡지 않았으면 null이다.
  final String? role;

  /// 운영자를 넣고 뺄 수 있는지.
  final bool leader;

  /// 거짓이면 맡은 학생에게만 온다. 까닭은 [stopReason]이다.
  final bool open;

  /// 멈춘 것이 아니라 지운 계정인지.
  final bool deleted;
  final String? stopReason;
  final bool hasStory;
  final bool storySeen;

  /// 이 단체의 이름으로 올릴 때 고를 계정. 맡지 않았으면 null이다.
  OfficialAccount? get account => switch (role) {
    final role? => OfficialAccount(
      id: id,
      isClub: isClub,
      name: name,
      logoUrl: logoUrl,
      role: role,
      open: open,
      deleted: deleted,
    ),
    null => null,
  };

  OfficialProfile withFollow({required bool following, required bool notified}) => OfficialProfile(
    id: id,
    isClub: isClub,
    kind: kind,
    name: name,
    introduction: introduction,
    logoUrl: logoUrl,
    followerCount: followerCount + (following ? 1 : 0) - (this.following ? 1 : 0),
    postCount: postCount,
    following: following,
    notified: notified,
    role: role,
    leader: leader,
    open: open,
    deleted: deleted,
    stopReason: stopReason,
    hasStory: hasStory,
    storySeen: storySeen,
  );
}

/// 단체를 맡은 학생. 같은 단체를 맡은 학생만 볼 수 있다.
typedef OfficialOperator = ({String memberId, String name, ProfileFace avatar, String role, bool me});

/// 운영자로 넣기 전에 학번으로 찾은 학생.
typedef OfficialCandidate = ({String studentId, String name, String? major, ProfileFace avatar});

/// 단체의 이름으로 실제로 올린 학생. 서버가 같은 단체를 맡은 학생에게만 준다.
typedef Uploader = ({String name, bool me});
