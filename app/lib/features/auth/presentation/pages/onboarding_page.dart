import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/edge_swipe_back.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/solid_art.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../../router/locations.dart';
import '../../../notice/domain/entities/notice_category.dart';
import '../../../notice/presentation/widgets/interest_rays.dart';
import '../../auth_providers.dart';
import '../../domain/entities/profile.dart';
import '../../domain/entities/signup_draft.dart';
import '../leave_auth.dart';
import '../providers/invite_code_provider.dart';
import '../providers/me_provider.dart';
import '../widgets/auth_layout.dart';
import '../widgets/consent_step.dart';
import '../widgets/more_step.dart';
import '../widgets/pick_step.dart';
import '../widgets/step_bar.dart';

/// 로그인 화면이 넘기는 값: 가입 표와, 마친 뒤 이어서 할 일.
typedef OnboardingExtra = ({SignupDraft draft, VoidCallback? onLoggedIn});

const _doneTop = 40.0; // 마지막 화면의 글이 시작하는 높이

enum _Step { consent, pick, more, goal, done }

/// 처음 온 학생의 설정: 동의, 관심 분야, 더 알려 주기, 하고 싶은 일, 끝.
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key, this.draft, this.from, this.onLoggedIn});

  final SignupDraft? draft;
  final String? from;
  final VoidCallback? onLoggedIn;

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  // 가입 표는 메모리에만 있다. 화면을 다시 그릴 때 잃지 않게 처음 값을 잡아 둔다
  late final SignupDraft? _draft = widget.draft;
  final _goal = TextEditingController();
  final _inviteCode = TextEditingController();
  var _step = _Step.consent;
  var _picked = <NoticeCategory>[];
  var _values = <ProfileField, ProfileEntry>{};
  ProfileField? _asking;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _inviteCode.text = ref.read(inviteCodeProvider);
    // 앱이 다시 켜져 가입 표가 사라졌으면 로그인부터 다시 한다
    if (_draft == null) WidgetsBinding.instance.addPostFrameCallback((_) => _toLogin());
  }

  @override
  void dispose() {
    _goal.dispose();
    _inviteCode.dispose();
    super.dispose();
  }

  void _toLogin() {
    if (mounted) context.pushReplacement(loginLocation(widget.from), extra: widget.onLoggedIn);
  }

  void _go(_Step step) => setState(() => _step = step);

  void _back() {
    if (_busy) return;
    switch (_step) {
      case _Step.consent:
        _toLogin();
      case _Step.more when _asking != null:
        setState(() => _asking = null);
      case _Step.pick || _Step.more || _Step.goal:
        _go(_Step.values[_step.index - 1]);
      case _Step.done:
        leaveAuth(context, widget.from, widget.onLoggedIn);
    }
  }

  Future<void> _decline() async {
    try {
      await ref.read(authRepositoryProvider).signup(_draft!.ticket, agreed: false);
    } on AppException {
      // 나가는 길이라 실패해도 그대로 나간다. 서버가 받아 둔 값은 시간이 지나면 사라진다
    }
    _toLogin();
  }

  // 가입한 뒤에는 넣을 수 없어 틀린 코드를 먼저 알린다. 확인하지 못했으면 그대로 가입한다
  Future<bool> _isWrongInvite(String code) async {
    if (code.isEmpty) return false;
    try {
      return !(await ref.read(authRepositoryProvider).checkInviteCode(code)).valid;
    } on AppException {
      return false;
    }
  }

  Future<void> _finish(String careerGoal) async {
    if (_busy) return;
    setState(() => _busy = true);
    final secondMajor = _values[ProfileField.secondMajor];
    final inviteCode = _inviteCode.text.trim();
    if (await _isWrongInvite(inviteCode)) {
      if (!mounted) return;
      AppHaptics.error();
      showErrorNotice(context, '초대 코드가 달라요. 다시 확인하거나 비우고 가입해 주세요.');
      setState(() => _busy = false);
      return;
    }
    if (!mounted) return;
    try {
      await ref
          .read(authRepositoryProvider)
          .signup(
            _draft!.ticket,
            agreed: true,
            interests: _picked,
            careerGoal: careerGoal.trim(),
            profile: {..._values}..remove(ProfileField.secondMajor),
            inviteCode: inviteCode,
          );
      ref.read(inviteCodeProvider.notifier).keep('');
    } catch (error) {
      if (!mounted) return;
      final expired = error is AppException && error.statusCode == 410;
      AppHaptics.error();
      showErrorNotice(context, errorMessageOf(error));
      setState(() => _busy = expired);
      // 안내를 읽을 틈을 주고 로그인부터 다시 한다
      if (expired) Future.delayed(AppMotion.notice, _toLogin);
      return;
    }
    if (secondMajor != null) await _saveSecondMajor(secondMajor);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _step = _Step.done;
    });
  }

  // 동의 응답에 학과가 없어 복수전공·부전공은 가입한 뒤 주전공과 견주고 저장한다.
  // 가입은 이미 끝났으니 실패해도 멈추지 않고 알려 주기만 한다
  Future<void> _saveSecondMajor(ProfileEntry entry) async {
    try {
      final repository = ref.read(authRepositoryProvider);
      if ((await repository.getMe())?.major == entry.value) {
        if (mounted) showNotice(context, '주전공과 같은 학과는 빼고 저장했어요.');
        return;
      }
      await repository.saveProfile(ProfileField.secondMajor, entry);
      ref.invalidate(meProvider);
    } catch (error) {
      debugPrint('복수전공·부전공을 저장하지 못함: ${error.runtimeType}');
      if (mounted) showErrorNotice(context, '복수전공·부전공은 저장하지 못했어요. 내 정보에서 다시 넣어 주세요.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: EdgeSwipeBack(
        child: Scaffold(
          body: AnimatedSwitcher(
            duration: AppMotion.of(context, AppMotion.normal),
            switchInCurve: AppMotion.enter,
            child: KeyedSubtree(
              key: ValueKey((_step, _asking)),
              child: _draft == null ? const SizedBox.shrink() : _body(_draft),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(SignupDraft draft) {
    final header = _step == _Step.done ? null : StepBar(step: _step.index + 1, total: _Step.done.index);
    return switch (_step) {
      _Step.consent => ConsentStep(
        header: header!,
        items: draft.items,
        onAgree: () => _go(_Step.pick),
        onDecline: _decline,
      ),
      _Step.pick => PickStep(
        header: header!,
        picked: _picked,
        onChanged: (picked) => setState(() => _picked = picked),
        onPrev: _back,
        onNext: () => _go(_Step.more),
      ),
      _Step.more => MoreStep(
        header: header!,
        values: _values,
        asking: _asking,
        onAsk: (field) => setState(() => _asking = field),
        onChanged: (values) => setState(() => _values = values),
        onPrev: _back,
        onNext: () => _go(_Step.goal),
      ),
      _Step.goal => _goalStep(header!),
      _Step.done => _doneStep(),
    };
  }

  Widget _goalStep(Widget header) {
    final textTheme = Theme.of(context).textTheme;
    return AuthLayout(
      header: header,
      footer: [
        PrevNextRow(
          prev: AppButton(label: '이전', neutral: true, onPressed: _busy ? null : _back),
          next: AppButton(label: '다음', onPressed: _busy ? null : () => _finish(_goal.text)),
        ),
        AppLinkButton(label: '건너뛰기', onPressed: _busy ? null : () => _finish('')),
      ],
      children: [
        const Center(child: SolidArt(SolidScene.lost, height: stepArtHeight)),
        const SizedBox(height: AppSpace.s12),
        Text('어떤 일을 하고 싶어요?', style: textTheme.headlineMedium),
        const SizedBox(height: AppSpace.s12),
        Text('적어 두면 맞는 소식을 먼저 챙겨 드려요.', style: textTheme.bodyMedium),
        const SizedBox(height: AppSpace.s24),
        AppTextField(controller: _goal, hint: '예: 백엔드 개발자', maxLength: 100, textInputAction: TextInputAction.done),
        const SizedBox(height: AppSpace.s24),
        AppTextField(
          label: '친구 초대 코드 (선택)',
          controller: _inviteCode,
          hint: '예: ABCD2345',
          maxLength: 20,
          textInputAction: TextInputAction.done,
        ),
        const SizedBox(height: AppSpace.s8),
        Text('가입한 뒤에는 넣을 수 없어요.', style: textTheme.bodyMedium),
      ],
    );
  }

  Widget _doneStep() {
    final textTheme = Theme.of(context).textTheme;
    return AuthLayout(
      footer: [AppButton(label: '시작하기', onPressed: () => leaveAuth(context, widget.from, widget.onLoggedIn))],
      children: [
        const SizedBox(height: _doneTop),
        Text('준비됐어요', textAlign: TextAlign.center, style: textTheme.headlineMedium),
        const SizedBox(height: AppSpace.s12),
        Text('${_picked.first.label} 소식부터 챙겨 드릴게요.', textAlign: TextAlign.center, style: textTheme.bodyMedium),
        const SizedBox(height: AppSpace.s40),
        InterestRays(categories: _picked),
      ],
    );
  }
}
