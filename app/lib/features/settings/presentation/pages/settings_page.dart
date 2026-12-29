import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/analytics/screen_analytics.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/push/push_device.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../router/locations.dart';
import '../../../ai_connect/ai_connect_providers.dart';
import '../../../ai_connect/presentation/widgets/make_with_ai_row.dart' show aiConnectPath;
import '../../../auth/auth_providers.dart';
import '../../../auth/presentation/ask_login.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../course/presentation/providers/course_data_providers.dart';
import '../../../me/presentation/widgets/detail_layout.dart' show currentOf;
import '../../settings_providers.dart';
import '../providers/notification_settings_provider.dart';

/// 앱을 쓰는 방법: 계정, 알림과 진동, 도움, 앱 정보. 로그인하지 않아도 열린다.
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  bool _busy = false;

  Future<void> _logout() async {
    if (_busy || !await showConfirmDialog(context, title: '로그아웃할까요?', confirmLabel: '로그아웃하기') || !mounted) return;
    var message = '로그아웃했어요';
    var kind = NoticeKind.done;
    setState(() => _busy = true);
    try {
      await ref.read(authRepositoryProvider).logout();
    } on AppException catch (error) {
      // 서버에 닿지 못해도 이 기기의 로그인은 지워진다. 지우지 못한 때만 알린다
      if (error.reason == 'SESSION_NOT_CLEARED') {
        message = error.message;
        kind = NoticeKind.error;
      }
    }
    _done(message, kind);
  }

  Future<void> _withdraw() async {
    if (_busy) return;
    final confirmed = await showConfirmDialog(
      context,
      title: '정말 탈퇴할까요?',
      message:
          '커뮤니티와 피드에 쓴 글과 댓글, 스토리, 붙인 파일, 친구 목록, 보낸 문의, 저장한 공지와 관심 분야, 프로필, 포털과 학사정보시스템, 두드림, 집현캠퍼스에서 받은 정보, 남은 크레딧을 모두 지워요. '
          '지운 정보는 되돌릴 수 없어요. 보낸 채팅 메시지와 파일은 대화한 학생이 볼 수 있게 이름 없이 남겨요. 올린 족보는 이미 산 학생이 받을 수 있게 이름 없이 남겨요. '
          '단체 이름으로 올린 글과 스토리, 댓글은 누가 올렸는지 지우고 남겨요. '
          '가입 크레딧과 일일 보상을 받은 기록은 학번을 알아볼 수 없게 바꿔 남기고, 이용 제한을 받은 기록은 학번과 함께 남겨요.',
      confirmLabel: '탈퇴하기',
    );
    if (!confirmed || !mounted) return;
    var message = '탈퇴했어요';
    var kind = NoticeKind.done;
    setState(() => _busy = true);
    try {
      await ref.read(authRepositoryProvider).withdraw();
    } catch (error) {
      message = errorMessageOf(error);
      kind = NoticeKind.error;
    }
    _done(message, kind);
  }

  void _done(String message, NoticeKind kind) {
    if (!mounted) return;
    setState(() => _busy = false);
    showNotice(context, message, kind: kind);
  }

  void _openNotifications(bool loggedIn) {
    const path = '/settings/notifications';
    if (loggedIn) {
      context.push(path);
      return;
    }
    final router = GoRouter.of(context);
    askLogin(
      context,
      title: '로그인하고 알림을 골라 보세요',
      message: '저장한 공지의 마감이나 관심 분야 소식을 골라서 받을 수 있어요.',
      onLoggedIn: () => router.push(path),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final loggedIn = ref.watch(sessionTokenProvider) != null;
    final expiresAt = ref.watch(meProvider).value?.sessionExpiresAt;
    final version = ref.watch(appVersionProvider).value;
    return BackScaffold(
      title: '설정',
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.only(bottom: AppSpace.s32),
          children: [
            const SettingsHeading('계정', divided: false),
            if (loggedIn) ...[
              if (expiresAt != null) AppRow(label: '로그인 유지', value: '${_lastDay(expiresAt)}까지'),
              const _CampusRow(),
              const _AiRow(),
              AppRow(label: '로그아웃', onTap: _busy ? null : _logout),
            ] else
              AppRow(label: '로그인하기', onTap: () => context.push(loginLocation())),
            const SettingsHeading('알림과 진동'),
            AppRow(label: '알림 설정', value: _notificationState(), onTap: () => _openNotifications(loggedIn)),
            AppSwitchRow(
              label: '진동',
              description: '누르거나 고를 때 손끝으로 알려 드려요',
              value: settings.haptics,
              onChanged: settings.setHaptics,
            ),
            const SettingsHeading('도움'),
            AppRow(label: '문의하기', onTap: () => context.push('/me/inquiries/new')),
            AppRow(label: '내 문의', onTap: () => context.push('/me/inquiries')),
            AppRow(label: '앱 소개 보기', onTap: () => context.push('/intro')),
            const SettingsHeading('앱 정보'),
            AppRow(label: '이용약관', onTap: () => context.push('/terms')),
            AppRow(label: '개인정보처리방침', onTap: () => context.push('/privacy')),
            AppSwitchRow(
              label: '이용 통계 보내기',
              description: '어떤 화면을 많이 쓰는지 알아보고 서비스를 고쳐요. 이름과 학번은 보내지 않아요',
              value: settings.usageStats,
              onChanged: ref.read(screenAnalyticsProvider).setEnabled,
            ),
            // 웹은 바닥줄에 둔다. 학교 계정이 없는 저작권자도 여기서 들어간다
            AppRow(label: '저작권 삭제 요청', onTap: () => context.push('/takedown')),
            AppRow(
              label: '오픈소스 라이선스',
              onTap: () => showLicensePage(context: context, applicationName: '세종캠퍼스', applicationVersion: version),
            ),
            AppRow(label: '버전', value: version),
            // 로그아웃과 헷갈려 누르지 않게 맨 아래에 작게 둔다
            if (loggedIn)
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s16, AppSpace.s20, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  // 버튼의 최소 너비가 글보다 넓어 글이 다른 줄보다 안쪽으로 밀린다
                  child: TextButtonTheme(
                    data: TextButtonThemeData(style: TextButton.styleFrom(minimumSize: const Size(0, 48))),
                    child: AppLinkButton(label: '탈퇴하기', onPressed: _busy ? null : _withdraw),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // 휴대폰에서 막아 두었으면 앱에서 켜도 오지 않는다. 아직 모르면 비워 둔다
  String? _notificationState() {
    final enabled = ref.watch(notificationSettingsProvider).value?.enabled;
    final allowed = ref.watch(pushAllowedProvider).value;
    if (enabled == null || allowed == null) return null;
    return enabled && allowed ? '켜짐' : '꺼짐';
  }

  // 로그인은 학기가 끝나는 날 0시(한국 시각)에 풀린다. 화면에는 그 전날을 적는다
  String _lastDay(DateTime expiresAt) {
    final day = expiresAt.toUtc().add(const Duration(hours: 9)).subtract(const Duration(days: 1));
    return '${day.year}년 ${day.month}월 ${day.day}일';
  }
}

/// 집현캠퍼스 연결 상태. 연결했으면 끊을 수 있는 내 과목 설정을, 아니면 연결하는 화면을 연다.
class _CampusRow extends ConsumerWidget {
  const _CampusRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connection = ref.watch(courseConnectionProvider).value;
    final (value, path) = switch (connection) {
      // 받지 못했을 때의 안내는 내 과목 화면에 있다
      null => (null, '/courses'),
      (connected: true, passwordRequired: false, collecting: _, checkedAt: _) => ('연결했어요', '/courses/settings'),
      (connected: true, passwordRequired: true, collecting: _, checkedAt: _) => ('다시 연결하기', '/courses/connect'),
      _ => ('연결하기', '/courses/connect'),
    };
    return AppRow(label: '집현캠퍼스', value: value, onTap: () => context.push(path));
  }
}

/// 연결한 AI의 수. 받지 못했을 때의 안내는 AI 연결 화면에 있다.
class _AiRow extends ConsumerWidget {
  const _AiRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = currentOf(ref.watch(aiConnectionsProvider))?.length;
    return AppRow(
      label: 'AI 연결',
      value: count == null ? null : (count == 0 ? '연결하기' : '$count개'),
      onTap: () => context.push(aiConnectPath),
    );
  }
}

/// 설정 묶음의 이름. 홈의 구역처럼 굵은 선으로 앞 묶음과 나눈다. 화면의 첫 묶음이면 [divided]를 끈다.
class SettingsHeading extends StatelessWidget {
  const SettingsHeading(this.text, {super.key, this.divided = true});

  final String text;
  final bool divided;

  @override
  Widget build(BuildContext context) => Container(
    margin: EdgeInsets.only(top: divided ? AppSpace.s16 : 0),
    decoration: divided
        ? BoxDecoration(
            border: Border(top: BorderSide(color: context.colors.bgBasement, width: 8)),
          )
        : null,
    padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s24, AppSpace.s20, AppSpace.s4),
    child: Semantics(header: true, child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
  );
}
