import '../../../auth/domain/entities/introduction.dart';
import 'feed_member.dart';

/// 나와 이 학생의 사이. requested는 내가 보낸 요청, received는 내가 받은 요청이다. 이름은 서버의 FriendRelation과 같다.
enum FriendRelation { none, requested, received, friend }

/// 사진을 모아 보는 프로필.
class FeedProfile {
  const FeedProfile({
    required this.member,
    required this.mine,
    required this.relation,
    required this.introduction,
    required this.interests,
    required this.postCount,
    required this.hasStory,
    required this.storySeen,
  });

  final FeedMember member;
  final bool mine;
  final FriendRelation relation;

  /// 프로필을 공개한 학생과 나에게만 있다.
  final Introduction? introduction;
  final List<String> interests;
  final int postCount;
  final bool hasStory;
  final bool storySeen;
}
