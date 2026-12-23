import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../router/locations.dart';
import '../../domain/entities/signup_draft.dart';
import '../leave_auth.dart';
import '../widgets/login_sheet.dart';
import '../widgets/night_campus.dart';
import '../widgets/terms_note.dart';

const _shade = 96.0; // 글 위쪽으로 그림이 어두워지는 길이

/// 밤 캠퍼스가 화면을 채우고, 단추를 누르면 입력칸이 아래에서 올라온다. 기기 설정과 상관없이 늘 어둡다.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.from, this.onLoggedIn});

  /// 로그인한 뒤에 갈 화면. 없으면 보던 화면으로 돌아간다.
  final String? from;

  /// 로그인한 뒤에 이어서 할 일.
  final VoidCallback? onLoggedIn;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  static final _night = buildTheme(Brightness.dark);

  void _open() => showAppBottomSheet<void>(context, builder: (_) => LoginSheet(onLoggedIn: _leave));

  void _leave(SignupDraft? draft) {
    if (!mounted) return;
    if (draft == null) return leaveAuth(context, widget.from, widget.onLoggedIn);
    context.pushReplacement(onboardingLocation(widget.from), extra: (draft: draft, onLoggedIn: widget.onLoggedIn));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = _night.textTheme;
    final ground = AppColors.dark.bgDefault;
    return Theme(
      data: _night,
      child: BackScaffold(
        overPicture: true,
        body: Stack(
          children: [
            const Positioned.fill(child: NightCampus()),
            Align(
              alignment: Alignment.bottomCenter,
              child: SingleChildScrollView(
                reverse: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: _shade,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [ground.withValues(alpha: 0), ground],
                          ),
                        ),
                      ),
                    ),
                    ColoredBox(
                      color: ground,
                      child: SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(keepWords('흩어진 학교 소식을\n나에게 이어 드릴게요'), style: textTheme.headlineMedium),
                              const SizedBox(height: AppSpace.s8),
                              Text(keepWords('마감과 지원 자격까지 챙겨 드려요.'), style: textTheme.bodyLarge),
                              const SizedBox(height: AppSpace.s24),
                              AppButton(label: '세종대 포털 계정으로 로그인하기', onPressed: _open),
                              const SizedBox(height: AppSpace.s12),
                              const TermsNote(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
