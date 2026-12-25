import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/widgets/auth_layout.dart';
import '../../../classroom/presentation/widgets/school_connect_view.dart';
import '../../course_providers.dart';
import '../widgets/course_sections.dart';

const _facts = [
  ('M12 4v11M7.500 11l4.500 4.500 4.500-4.500M5 19.500h14', '가져와요', '이번 학기 과목, 공지와 자료의 제목, 과제 마감과 제출 여부, 영상 시청 기간'),
  ('M6 11h12v8.500H6ZM8.500 11V8a3.500 3.500 0 0 1 7 0v3', '저장해요', '가져온 제목과 날짜, 암호화한 학교 비밀번호. 비밀번호는 탈퇴하면 바로 지워요.'),
  (
    'M4 10c2 3 5 4.500 8 4.500s6-1.500 8-4.500M7 13.500l-1.500 2.500M12 14.500v3M17 13.500l1.500 2.500',
    '열지 않아요',
    '영상과 퀴즈는 열지 않아서 출석에 영향이 없어요.',
  ),
  (
    'M10 14a4 4 0 0 0 5.700 0l3-3a4 4 0 0 0-5.700-5.700l-1 1M14 10a4 4 0 0 0-5.700 0l-3 3a4 4 0 0 0 5.700 5.700l1-1',
    '언제든 끊을 수 있어요',
    '내 과목 설정에서 끊으면 가져온 제목과 날짜를 바로 지워요.',
  ),
];

/// 집현캠퍼스 연결 안내. 무엇을 가져오고 저장하는지 알리고 동의를 받는다.
class CourseConnectPage extends ConsumerStatefulWidget {
  const CourseConnectPage({super.key});

  @override
  ConsumerState<CourseConnectPage> createState() => _CourseConnectPageState();
}

class _CourseConnectPageState extends ConsumerState<CourseConnectPage> {
  bool _busy = false;

  /// 저장한 학교 비밀번호가 없거나 학교가 거절했다.
  bool _needsPassword = false;

  Future<void> _connect() async {
    setState(() => _busy = true);
    try {
      await ref.read(courseRepositoryProvider).connect();
      if (!mounted) return;
      AppHaptics.success();
      refreshCourses(ref);
      context.canPop() ? context.pop() : context.go('/courses');
    } catch (error) {
      if (!mounted) return;
      final needsPassword = error is AppException && error.reason == 'SCHOOL_LOGIN_REQUIRED';
      if (!needsPassword) showErrorNotice(context, errorMessageOf(error));
      setState(() {
        _busy = false;
        _needsPassword = needsPassword;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_needsPassword) {
      return BackScaffold(
        body: SchoolConnectView(
          onConnected: () {
            setState(() => _needsPassword = false);
            _connect();
          },
        ),
      );
    }
    final textTheme = Theme.of(context).textTheme;
    return BackScaffold(
      body: AuthLayout(
        footer: [
          AppButton(label: _busy ? '연결하고 있어요' : '동의하고 연결하기', onPressed: _busy ? null : _connect),
          AppLinkButton(label: '연결하지 않고 나가기', onPressed: () => context.canPop() ? context.pop() : context.go('/')),
        ],
        children: [
          Text(keepWords('집현캠퍼스를\n연결할까요?'), style: textTheme.headlineMedium),
          const SizedBox(height: AppSpace.s8),
          Text(keepWords('세종캠퍼스는 학교가 만든 서비스가 아니에요. 내 계정으로 볼 수 있는 내 과목만 가져와요.'), style: textTheme.bodyMedium),
          const SizedBox(height: AppSpace.s12),
          for (final (index, (icon, title, detail)) in _facts.indexed) ...[
            if (index > 0) const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.s14,
                children: [
                  LineIcon(icon, color: context.colors.fgMuted),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: textTheme.bodyLarge),
                        Text(keepWords(detail), style: textTheme.bodyMedium),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
