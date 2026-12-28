import '../../../auth/domain/entities/avatar.dart';
import '../../domain/entities/official.dart';

const _club = 'CLUB';

OfficialAccount officialAccountFromJson(Map<String, dynamic> json) => OfficialAccount(
  id: json['id'] as String,
  isClub: json['type'] == _club,
  name: json['name'] as String,
  logoUrl: json['logoUrl'] as String?,
  role: json['role'] as String,
  open: json['open'] as bool,
  deleted: json['deleted'] as bool? ?? false,
);

OfficialProfile officialProfileFromJson(Map<String, dynamic> json) => OfficialProfile(
  id: json['id'] as String,
  isClub: json['type'] == _club,
  kind: json['kind'] as String,
  name: json['name'] as String,
  introduction: json['introduction'] as String? ?? '',
  logoUrl: json['logoUrl'] as String?,
  followerCount: json['followerCount'] as int,
  postCount: json['postCount'] as int,
  following: json['following'] as bool,
  notified: json['notified'] as bool,
  role: json['role'] as String?,
  leader: json['leader'] as bool,
  open: json['open'] as bool,
  deleted: json['deleted'] as bool? ?? false,
  stopReason: json['stopReason'] as String?,
  hasStory: json['hasStory'] as bool,
  storySeen: json['storySeen'] as bool,
);

OfficialOperator officialOperatorFromJson(Map<String, dynamic> json) => (
  memberId: json['memberId'] as String,
  name: json['name'] as String,
  avatar: faceOf(json['avatar'], json['photoUrl']),
  role: json['role'] as String,
  me: json['me'] as bool,
);

Uploader? uploaderFromJson(Object? json) => switch (json) {
  final Map<String, dynamic> uploader => (name: uploader['name'] as String, me: uploader['me'] as bool),
  _ => null,
};
