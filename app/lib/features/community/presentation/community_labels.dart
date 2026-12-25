import 'package:flutter/widgets.dart';

import '../../../core/theme/app_haptics.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/widgets/notice_toast.dart';
import '../../auth/domain/entities/me.dart';
import '../../notice/presentation/notice_labels.dart';
import '../domain/entities/moderation.dart';
import '../domain/entities/post.dart';

// 웹(web/lib/community.ts)과 같은 글이다.

const heartPath = 'M12 19.5S4.5 15 4.5 9.6A4 4 0 0 1 12 7.6a4 4 0 0 1 7.5 2C19.5 15 12 19.5 12 19.5Z';

/// 커뮤니티의 공간. 게시판은 이 가운데 하나에 있거나 공간이 없다.
const spaces = [(universitySpace, '대학'), (graduateSpace, '대학원'), (freshmanSpace, '새내기')];

extension AuthorDisplayLabel on AuthorDisplay {
  String get label => switch (this) {
    AuthorDisplay.anonymous => '익명',
    AuthorDisplay.partial => '반익명',
    AuthorDisplay.full => '이름 공개',
  };

  /// 올리기 전에 보여 주는 내 이름. 실제로 올린 글의 이름은 서버가 만든다.
  String nameOf(Me me) {
    final name = switch (this) {
      AuthorDisplay.anonymous => label,
      AuthorDisplay.partial => '${me.name.characters.first}**',
      AuthorDisplay.full => me.name,
    };
    return [if (me.admissionYear.isNotEmpty) '${me.admissionYear}학번', ?me.major, name].join(' ');
  }
}

/// 서버는 댓글의 이름 표시를 따로 주지 않아 이름으로 안다. "22학번 컴퓨터공학과 익명 3"처럼 끝난다.
bool isAnonymous(String author) => RegExp(r'(^| )익명( \d+)?$').hasMatch(author);

extension ReportReasonLabel on ReportReason {
  String get label => switch (this) {
    ReportReason.abuse => '욕설이나 비방이에요',
    ReportReason.spam => '광고나 도배예요',
    ReportReason.privacy => '개인정보가 들어 있어요',
    ReportReason.sexual => '음란하거나 불쾌해요',
    ReportReason.prohibitedTrade => '금지된 거래예요',
    ReportReason.other => '다른 이유가 있어요',
  };
}

/// 올린 때: "방금", "5분 전", "3시간 전", "12월 20일".
String ago(DateTime at) {
  final passed = DateTime.now().difference(at);
  if (passed.inMinutes < 1) return '방금';
  if (passed.inHours < 1) return '${passed.inMinutes}분 전';
  if (passed.inDays < 1) return '${passed.inHours}시간 전';
  return monthDay(at.toUtc().add(const Duration(hours: 9)));
}

/// 요청이 실패하면 서버가 알려 준 까닭을 띄운다. 성공했는지를 돌려준다.
Future<bool> attempt(BuildContext context, Future<void> Function() action) async {
  try {
    await action();
    return true;
  } catch (error) {
    AppHaptics.error();
    if (context.mounted) showErrorNotice(context, errorMessageOf(error));
    return false;
  }
}
