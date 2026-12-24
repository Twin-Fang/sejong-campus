/// 분야. 이름을 대문자로 바꾸면 서버의 코드다.
enum ShowcaseCategory {
  course('수강신청'),
  graduation('졸업'),
  facility('시설'),
  life('생활'),
  etc('기타');

  const ShowcaseCategory(this.label);

  final String label;
}

enum ShowcaseStatus {
  pending('승인을 기다려요'),
  approved('공개하고 있어요'),
  rejected('반려됐어요'),
  hidden('관리자가 숨겼어요');

  const ShowcaseStatus(this.label);

  final String label;
}

/// 학생이 만든 앱이나 사이트.
class Showcase {
  const Showcase({
    required this.id,
    required this.name,
    required this.summary,
    required this.description,
    required this.category,
    required this.maker,
    required this.color,
    this.webUrl,
    this.appUrl,
    this.imageId,
    this.imageUrl,
  });

  final String id;
  final String name;
  final String summary;
  final String description;
  final ShowcaseCategory category;
  final String maker;

  /// 포스터 배경색. `#RRGGBB`다.
  final String color;
  final String? webUrl;
  final String? appUrl;
  final String? imageId;
  final String? imageUrl;
}

/// 지금 보여 줄 광고. [id]는 서비스가 아니라 광고의 id다.
class ShowcaseAd {
  const ShowcaseAd({required this.id, required this.showcase});

  final String id;
  final Showcase showcase;
}

class ShowcaseList {
  const ShowcaseList({required this.ad, required this.showcases});

  final ShowcaseAd? ad;
  final List<Showcase> showcases;
}

class MyShowcase {
  const MyShowcase({required this.showcase, required this.status, this.rejectReason});

  final Showcase showcase;
  final ShowcaseStatus status;
  final String? rejectReason;
}

/// 신청하거나 고칠 때 보내는 값. [imageFileId]가 null이면 이미지가 없다.
class ShowcaseDraft {
  const ShowcaseDraft({
    required this.name,
    required this.summary,
    required this.description,
    required this.category,
    required this.maker,
    required this.webUrl,
    required this.appUrl,
    required this.color,
    required this.imageFileId,
  });

  final String name;
  final String summary;
  final String description;

  /// 고르지 않았으면 null이고 서버가 알려 준다.
  final ShowcaseCategory? category;
  final String maker;
  final String webUrl;
  final String appUrl;
  final String color;
  final String? imageFileId;
}
