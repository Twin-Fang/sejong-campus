/// 앱 관리 화면의 값들. 서버의 `/api/app-admin/**`에서 온다.
library;

import '../../../student_news/domain/entities/student_news.dart' show StudentNewsContent;

/// 처리할 일의 건수.
typedef AdminPending = ({int inquiries, int reports, int clubs, int showcases, int studentNews, int replies});

extension AdminPendingTotal on AdminPending {
  int get total => inquiries + reports + clubs + showcases + studentNews + replies;
}

/// 앱에서 바꿀 수 있는 설정의 이름.
abstract final class AdminKey {
  static const maintenance = 'app.maintenance.enabled';
  static const maintenanceMessage = 'app.maintenance.message';
  static const maintenanceEnd = 'app.maintenance.ends-at';
  static const dailyAnswers = 'chat.daily-answers';
}

/// 앱을 나눠 배포하는 두 휴대폰. 최소 버전과 안내 글을 따로 정한다.
enum AppPlatform {
  ios('ios', 'iPhone', 'App Store'),
  android('android', 'Android', 'Google Play');

  const AppPlatform(this.code, this.label, this.store);

  final String code;
  final String label;
  final String store;

  String get versionKey => 'app.$code.min-version';
  String get messageKey => 'app.$code.update-message';
}

typedef AdminSetting = ({String value, DateTime? updatedAt, String? updatedBy});

class AdminSettings {
  const AdminSettings({required this.values, required this.answeredToday});

  final Map<String, AdminSetting> values;

  /// 오늘 AI가 답한 수.
  final int answeredToday;

  String operator [](String key) => values[key]!.value;

  bool get isMaintaining => this[AdminKey.maintenance] == 'true';

  /// 점검이 끝나는 예정 시각(서울). 정하지 않았으면 null이다.
  DateTime? get maintenanceEnd => DateTime.tryParse(this[AdminKey.maintenanceEnd]);
}

class AdminPopup {
  const AdminPopup({
    required this.id,
    required this.title,
    required this.body,
    required this.url,
    required this.startsAt,
    required this.endsAt,
    required this.enabled,
  });

  final String id;
  final String title;
  final String body;

  /// 링크가 없으면 비어 있다.
  final String url;
  final DateTime startsAt;
  final DateTime endsAt;
  final bool enabled;

  bool get isShown {
    final now = DateTime.now();
    return enabled && !startsAt.isAfter(now) && endsAt.isAfter(now);
  }
}

enum InquiryState {
  open('OPEN', '처리 전', '새로 온 문의를 모두 봤어요'),
  inProgress('IN_PROGRESS', '처리 중', '처리 중으로 바꾼 문의가 여기에 모여요'),
  done('DONE', '처리함', '처리한 문의가 여기에 모여요');

  const InquiryState(this.code, this.label, this.empty);

  final String code;
  final String label;
  final String empty;
}

class AdminInquiry {
  const AdminInquiry({
    required this.id,
    required this.typeLabel,
    required this.content,
    required this.state,
    required this.images,
    required this.answer,
    required this.createdAt,
    required this.sender,
    required this.environment,
    required this.screen,
    required this.handledBy,
    required this.handledAt,
    required this.version,
  });

  final String id;
  final String typeLabel;
  final String content;
  final InquiryState state;
  final List<AdminFile> images;
  final String? answer;
  final DateTime createdAt;
  final AdminPerson sender;

  /// 오류 제보에 함께 온 앱과 휴대폰. 없으면 비어 있다.
  final String environment;
  final String? screen;
  final String? handledBy;
  final DateTime? handledAt;

  /// 읽은 뒤에 다른 사람이 바꿨는지 서버가 견주는 값.
  final int version;
}

/// 글쓴 학생이나 보낸 학생.
typedef AdminPerson = ({String name, String studentId, String? major});

/// 받아 볼 파일. [path]는 관리자만 받는 주소다.
typedef AdminFile = ({String name, String contentType, int sizeBytes, String path});

class ClubApplication {
  const ClubApplication({
    required this.id,
    required this.clubName,
    required this.student,
    required this.gradeCode,
    required this.role,
    required this.president,
    required this.evidence,
    required this.createdAt,
  });

  final String id;
  final String clubName;
  final AdminPerson student;

  /// 신청한 권한. 권한을 고르기 전에 낸 신청이면 null이고 [role]이 직접 적은 글이다.
  final String? gradeCode;
  final String role;

  /// 지금 회장. 있으면 회장으로 승인할 수 없다.
  final String? president;
  final String evidence;
  final DateTime createdAt;
}

/// 확인할 학생 소식. 올라간 소식을 고친 것([isEdit])이면 값은 고친 내용이다.
class StudentNewsApplication {
  const StudentNewsApplication({
    required this.content,
    required this.hostName,
    required this.isHostOpen,
    required this.student,
    required this.posterPaths,
    required this.isEdit,
    required this.id,
    required this.appliedAt,
    required this.version,
  });

  final String id;
  final StudentNewsContent content;

  /// 다른 학생에게 보일 올린 이름.
  final String hostName;

  /// 거짓이면 멈추거나 지운 계정이라 승인할 수 없다.
  final bool isHostOpen;

  /// 신청한 학생의 학번과 이름. 탈퇴했으면 null이다.
  final String? student;

  /// 관리자만 받는 주소.
  final List<String> posterPaths;
  final bool isEdit;
  final DateTime appliedAt;
  final int version;
}

class ShowcaseApplication {
  const ShowcaseApplication({
    required this.id,
    required this.name,
    required this.categoryCode,
    required this.summary,
    required this.description,
    required this.maker,
    required this.urls,
    required this.imageUrl,
    required this.createdAt,
    required this.version,
  });

  final String id;
  final String name;
  final String categoryCode;
  final String summary;
  final String description;
  final String maker;
  final List<String> urls;
  final String? imageUrl;
  final DateTime createdAt;
  final int version;
}
