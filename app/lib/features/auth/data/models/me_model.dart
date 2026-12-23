import '../../../notice/domain/entities/notice_category.dart';
import '../../domain/entities/me.dart';
import '../../domain/entities/profile.dart';

/// 서버의 MemberResponse.
Me meFromJson(Map<String, dynamic> json) {
  final codes = {for (final category in NoticeCategory.values) category.name.toUpperCase(): category};
  final gpa = json['gpa'] as num?;
  final language = json['language'] as Map<String, dynamic>?;
  final secondMajor = json['secondMajor'] as Map<String, dynamic>?;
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
  );
}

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
