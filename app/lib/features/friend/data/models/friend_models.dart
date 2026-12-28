import '../../../auth/domain/entities/avatar.dart';
import '../../domain/entities/friend.dart';

/// "컴퓨터공학과 · 23학번". 학과나 입학 연도를 모르면 뺀다.
String studentAbout(Map<String, dynamic> json) {
  final year = json['admissionYear'] as String? ?? '';
  return [?json['major'] as String?, if (year.isNotEmpty) '$year학번'].join(' · ');
}

/// 서버의 FriendResponse.
Friend friendFromJson(Map<String, dynamic> json) => Friend(
  memberId: json['memberId'] as String,
  name: json['name'] as String,
  about: studentAbout(json),
  avatar: faceOf(json['avatar'], json['photoUrl']),
  relation: FriendRelation.values.byName((json['relation'] as String).toLowerCase()),
);

List<Friend> friendsFromJson(Object? rows) => [
  for (final row in (rows! as List).cast<Map<String, dynamic>>()) friendFromJson(row),
];
