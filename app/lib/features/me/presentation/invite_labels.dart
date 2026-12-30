import '../../../core/format.dart';
import '../domain/entities/invite.dart';

/// 누가 얼마를 받는지. 관리자가 0으로 정한 쪽은 말하지 않는다. 웹의 lib/invite.ts와 같은 말을 쓴다.
String inviteAbout(Invite invite) {
  final mine = commaText(invite.inviterAmount), friends = commaText(invite.inviteeAmount);
  return switch ((invite.inviterAmount, invite.inviteeAmount)) {
    (0, 0) => '친구에게 세종캠퍼스를 알려 주세요.',
    (_, 0) => '친구가 처음 가입하면 내가 $mine크레딧을 바로 받아요.',
    (0, _) => '친구가 처음 가입하면 친구가 $friends크레딧을 바로 받아요.',
    _ when mine == friends => '친구가 처음 가입하면 둘 다 $mine크레딧을 바로 받아요.',
    _ => '친구가 처음 가입하면 친구는 $friends크레딧, 나는 $mine크레딧을 바로 받아요.',
  };
}
