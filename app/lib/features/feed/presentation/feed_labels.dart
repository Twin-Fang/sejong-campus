import '../../official/presentation/official_labels.dart';
import '../domain/entities/feed_member.dart';
import '../domain/entities/feed_post.dart';

const photoPath =
    'M5 5h14a1 1 0 0 1 1 1v12a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1ZM4.5 16l4.5-4.5 3.5 3.5 2.5-2.5 4.5 4.5M15.5 9v.1';
const peoplePath =
    'M9 5a3 3 0 1 0 0 6a3 3 0 1 0 0-6M3.5 19a5.5 5.5 0 0 1 11 0M15.5 5.4a3 3 0 0 1 0 5.2M17 14.2a5.5 5.5 0 0 1 3.5 4.8';
const personPath = 'M12 4.5a3.5 3.5 0 1 0 0 7a3.5 3.5 0 1 0 0-7M5 20a7 7 0 0 1 14 0';
const plusPath = 'M12 5v14M5 12h14';
const closePath = 'M7 7l10 10M17 7L7 17';
const chatPath = 'M5 5h14a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1h-8l-5 3v-3H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1Z';
const markPath = 'M6.5 4.5h11v15.5l-5.5-4-5.5 4Z';
const layersPath = 'M8 8h11v11H8zM5 16V5h11';
const alertPath = 'M12 4.5 20.5 19h-17ZM12 10.5v3.5M12 16.6v.1';
const newsPath = 'M9 4.5h6M10 4.5v6L8 14h8l-2-3.5v-6M12 14v5.5';
const checkPath = 'M5 12.5l4.5 4.5L19 7.5';

/// 올린 학생이나 단체의 프로필.
String authorPath(FeedMember author) => author.official == null ? '/members/${author.id}' : accountPath(author.id);

/// "OO 님". 단체는 이름만 부른다.
String authorLabel(FeedMember author) => author.official == null ? '${author.name} 님' : author.name;

/// "24학번 · 국어국문학과"
String aboutOf(FeedMember member) =>
    [if (member.admissionYear.isNotEmpty) '${member.admissionYear}학번', ?member.major].join(' · ');

extension FeedAudienceLabel on FeedAudience {
  String get label => switch (this) {
    FeedAudience.all => '모두',
    FeedAudience.friends => '친구에게만',
  };

  String get icon => this == FeedAudience.all ? personPath : peoplePath;

  /// [friends]는 내 친구 수다. 아직 모르면 null이다.
  String detail(int? friends) => switch ((this, friends)) {
    (FeedAudience.all, _) => '세종대 학생이면 볼 수 있어요',
    (_, null) => '친구만 볼 수 있어요',
    (_, 0) => '친구가 생기면 친구도 볼 수 있어요',
    (_, final count?) => '친구 $count명만 볼 수 있어요',
  };
}
