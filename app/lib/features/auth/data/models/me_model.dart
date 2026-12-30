import '../../../home/data/models/home_layout_model.dart';
import '../../../notice/domain/entities/notice_category.dart';
import '../../domain/entities/avatar.dart';
import '../../domain/entities/introduction.dart';
import '../../domain/entities/me.dart';
import '../../domain/entities/profile.dart';
import '../../domain/entities/public_profile.dart';

/// 서버의 MemberResponse.
Me meFromJson(Map<String, dynamic> json) {
  final codes = {for (final category in NoticeCategory.values) category.name.toUpperCase(): category};
  final gpa = json['gpa'] as num?;
  final language = json['language'] as Map<String, dynamic>?;
  final secondMajor = json['secondMajor'] as Map<String, dynamic>?;
  final introduction = json['introduction'] as Map<String, dynamic>?;
  final homeLayout = json['homeLayout'] as Map<String, dynamic>?;
  return Me(
    id: json['id'] as String,
    name: json['name'] as String,
    major: json['major'] as String?,
    grade: json['grade'] as String?,
    enrollmentStatus: json['enrollmentStatus'] as String?,
    interests: [for (final interest in json['interests'] as List<dynamic>) ?codes[(interest as Map)['code']]],
    careerGoal: json['careerGoal'] as String? ?? '',
    sessionExpiresAt: DateTime.parse(json['sessionExpiresAt'] as String),
    remainingToday: json['remainingToday'] as int,
    credit: json['credit'] as int?,
    freeQuestions: json['freeQuestions'] as int? ?? 0,
    profile: {
      if (gpa != null) ProfileField.gpa: ProfileEntry(_number(gpa)),
      if (language != null)
        ProfileField.language: ProfileEntry(_number(language['score'] as num), language['test'] as String),
      if (secondMajor != null)
        ProfileField.secondMajor: ProfileEntry(
          secondMajor['department'] as String,
          secondMajor['kind'] == 'MINOR' ? '부전공' : '복수전공',
        ),
    },
    communityConsented: json['communityConsented'] as bool? ?? false,
    admissionYear: json['admissionYear'] as String? ?? '',
    avatar: faceOf(json['avatar'], json['photoUrl']),
    introduction: introduction == null ? null : introductionFromJson(introduction),
    profileHidden: json['profileHidden'] as bool? ?? false,
    homeLayout: homeLayout == null ? null : homeLayoutFromJson(homeLayout),
    searchable: json['searchable'] as bool? ?? true,
    appAdmin: json['appAdmin'] as bool? ?? false,
    gpaFromSchool: json['gpaFromSchool'] as bool? ?? false,
  );
}

/// 서버의 PublicProfileResponse.
PublicProfile publicProfileFromJson(Map<String, dynamic> json) => PublicProfile(
  name: json['name'] as String,
  admissionYear: json['admissionYear'] as String,
  major: json['major'] as String?,
  interests: (json['interests'] as List<dynamic>).cast<String>(),
  introduction: introductionFromJson(json['introduction'] as Map<String, dynamic>),
  avatar: faceOf(json['avatar'], json['photoUrl']),
);

/// 서버의 Introduction 모양. 넣지 않은 링크는 null이다.
Map<String, Object?> introductionToJson(Introduction introduction) => {
  'headline': introduction.headline,
  'about': introduction.about,
  for (final link in ProfileLink.values) link.name: introduction.links[link],
  'published': introduction.published,
};

Introduction introductionFromJson(Map<String, dynamic> json) => Introduction(
  headline: json['headline'] as String,
  about: json['about'] as String,
  links: {for (final link in ProfileLink.values) link: ?json[link.name] as String?},
  published: json['published'] as bool,
);

/// 서버의 ProfileRequest 모양. 값이 null이면 지운다.
Map<String, Object?> profileToJson(Map<ProfileField, ProfileEntry?> profile) => {
  for (final MapEntry(key: field, value: entry) in profile.entries)
    field.name: entry == null
        ? null
        : switch (field) {
            ProfileField.gpa => num.parse(entry.value),
            ProfileField.language => {'test': entry.kind, 'score': num.parse(entry.value)},
            ProfileField.secondMajor => {'kind': entry.kind == '부전공' ? 'MINOR' : 'DOUBLE', 'department': entry.value},
          },
};

// 850.0처럼 온 값은 "850"으로 보인다
String _number(num value) => value == value.roundToDouble() ? '${value.round()}' : '$value';
