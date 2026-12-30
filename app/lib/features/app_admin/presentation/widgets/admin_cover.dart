import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_auth/local_auth.dart';
// 안드로이드 확인 창의 글을 한국어로 넣는 길이 이것뿐이다. local_auth가 늘 함께 가져온다
// ignore: depend_on_referenced_packages
import 'package:local_auth_android/local_auth_android.dart' show AndroidAuthMessages;

import '../../../../core/keep_words.dart';
import '../../../../core/links/open_settings.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/network/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../auth/domain/entities/avatar.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../admin_lock.dart';
import '../providers/admin_providers.dart';

const _facePath =
    'M4 8V6a2 2 0 0 1 2-2h2M16 4h2a2 2 0 0 1 2 2v2M20 16v2a2 2 0 0 1-2 2h-2M8 20H6a2 2 0 0 1-2-2v-2M9 9v1.5M15 9v1.5M12 9v4h-1M9 15.5a4.5 4.5 0 0 0 6 0';
const _fingerPath =
    'M6 17c1-1.5 1-3 1-5a5 5 0 0 1 9.5-2.2M17 13c0 2.5-.3 4.5-1 6.5M12 12c0 3.5-.5 6-2 8.5M4 13c0-6 3-9 8-9 3 0 5.5 1.5 7 4M20 12v3';
const _lockPath = 'M7 11V8a5 5 0 0 1 10 0v3M6 11h12v9H6Z';

/// 휴대폰에서 본인을 확인하는 방법.
enum _Method {
  face(_facePath, 'Face ID로 확인하기'),
  touch(_fingerPath, 'Touch ID로 확인하기'),
  biometric(_fingerPath, '얼굴이나 지문으로 확인하기'),
  passcode(_lockPath, '휴대폰 암호로 열기'),

  /// 휴대폰에 암호조차 없다.
  none(_lockPath, '휴대폰 설정 열기');

  const _Method(this.icon, this.label);

  final String icon;
  final String label;
}

/// 관리 화면을 덮는 가림막. 얼굴, 지문, 휴대폰 암호로 확인해야 걷히고, 앱을 나갔다 오면 다시 덮는다.
/// 보던 화면은 아래에 그대로 둬서 적던 글이 남는다. 창과 시트까지 덮도록 Navigator 바깥에 한 번만 둔다.
class AdminCover extends ConsumerStatefulWidget {
  const AdminCover({super.key, required this.router, required this.child});

  final GoRouter router;
  final Widget child;

  @override
  ConsumerState<AdminCover> createState() => _AdminCoverState();
}

class _AdminCoverState extends ConsumerState<AdminCover> {
  late final AdminLock _lock = ref.read(adminLockProvider);
  late final SessionStore _session = ref.read(sessionStoreProvider);
  late final AppLifecycleListener _lifecycle;
  late final ChildBackButtonDispatcher _backButton;
  final _auth = LocalAuthentication();

  _Method? _method;
  bool _wasInside = false;
  bool _isAsking = false;

  /// 확인 창이 떠 있는 채로 나갔다가 다시 들어왔다. 앞의 창이 닫히면 새로 묻는다.
  bool _shouldAskAgain = false;
  bool _hasFailed = false;

  /// 앱을 나갔다 와서 다시 확인한다.
  bool _isAgain = false;

  /// 앱 전환 화면처럼 앱이 잠시 물러나 있다. 다시 묻지는 않고 가리기만 한다.
  bool _isAside = false;

  @override
  void initState() {
    super.initState();
    _lock.addListener(_onLock);
    _session.addListener(_onSession);
    _lifecycle = AppLifecycleListener(onStateChange: _onLifecycle);
    // 덮고 있는 동안 기기의 뒤로 가기가 아래 화면을 닫지 않게 먼저 받는다
    _backButton = widget.router.backButtonDispatcher.createChildBackButtonDispatcher()..addCallback(_onBackButton);
  }

  @override
  void dispose() {
    _lock.removeListener(_onLock);
    _session.removeListener(_onSession);
    _lifecycle.dispose();
    _backButton.removeCallback(_onBackButton);
    super.dispose();
  }

  bool get _isCovering => _lock.isInside && (_lock.access != AdminAccess.open || _isAside);

  void _onLock() {
    if (_lock.isInside != _wasInside) {
      _wasInside = _lock.isInside;
      _isAgain = _hasFailed = false;
      _method = null;
      setRecentsVisible(!_wasInside).ignore();
      if (_wasInside) {
        unawaited(_enter());
      } else if (_isAsking) {
        _auth.stopAuthentication().ignore();
      }
    }
    if (_isCovering) _backButton.takePriority();
    setState(() {});
  }

  // 보는 중에 로그인이 풀리거나 다른 학생이 되면 관리 화면을 닫는다
  void _onSession() {
    if (_lock.isInside) _leave();
  }

  void _onLifecycle(AppLifecycleState state) {
    if (!_lock.isInside) return;
    final isResumed = state == AppLifecycleState.resumed;
    if (_isAside == isResumed) setState(() => _isAside = !isResumed);
    // 암호 창이 앱을 덮는 휴대폰이 있어, 확인하는 동안에는 나간 것으로 보지 않는다
    if (state == AppLifecycleState.hidden && !_isAsking) {
      _isAgain = true;
      _hasFailed = false;
      if (_lock.access == AdminAccess.open) _lock.lock();
    } else if (isResumed && _isAgain && !_hasFailed) {
      unawaited(_confirm());
    }
  }

  Future<void> _enter() async {
    if (!_session.isLoggedIn) return _leave();
    // 관리자가 아니면 본인 확인을 묻지 않는다. 방금 등록했을 수 있어 다시 읽고 정한다
    if (ref.read(meProvider).value?.appAdmin != true) {
      ref.invalidate(meProvider);
      try {
        final me = await ref.read(meProvider.future);
        if (me != null && !me.appAdmin) return _lock.deny();
      } catch (_) {
        // 서버에 닿지 못했으면 확인한 뒤의 요청이 까닭을 알린다
      }
    }
    _shouldAskAgain = _isAsking;
    if (mounted) await _confirm();
  }

  Future<void> _confirm() async {
    if (_isAsking || !_lock.isInside || _lock.access != AdminAccess.locked) return;
    _isAsking = true;
    try {
      final method = await _findMethod();
      if (!mounted) return;
      setState(() => _method = method);
      if (method == _Method.none) return;
      // 얼굴이나 지문이 안 되면 휴대폰이 암호로 여는 길을 함께 보인다
      final confirmed = await _auth.authenticate(
        localizedReason: '얼굴이나 지문, 휴대폰 암호로 관리 화면을 열어요',
        authMessages: const [AndroidAuthMessages(signInTitle: '세종캠퍼스 관리', signInHint: '본인인지 확인해 주세요')],
      );
      if (!mounted || !_lock.isInside) return;
      if (!confirmed) return setState(() => _hasFailed = true);
      _isAgain = _hasFailed = false;
      ref.invalidate(adminMeProvider);
      _lock.open();
      ref.read(adminRepositoryProvider).visit().ignore();
    } on LocalAuthException catch (error) {
      if (!mounted) return;
      final code = error.code;
      setState(() {
        if (code == LocalAuthExceptionCode.noCredentialsSet) _method = _Method.none;
        _hasFailed = code != LocalAuthExceptionCode.userCanceled && code != LocalAuthExceptionCode.systemCanceled;
      });
    } on PlatformException {
      if (mounted) setState(() => _hasFailed = true);
    } finally {
      _isAsking = false;
      if (_shouldAskAgain && mounted) {
        _shouldAskAgain = false;
        unawaited(_confirm());
      }
    }
  }

  Future<_Method> _findMethod() async {
    if (!await _auth.isDeviceSupported()) return _Method.none;
    final types = await _auth.getAvailableBiometrics();
    if (types.isEmpty) return _Method.passcode;
    if (defaultTargetPlatform == TargetPlatform.android) return _Method.biometric;
    return types.contains(BiometricType.face) ? _Method.face : _Method.touch;
  }

  // 권한이 빠졌을 수 있어 내 정보도 새로 읽는다
  void _leave() {
    ref.invalidate(meProvider);
    widget.router.go('/me');
  }

  Future<bool> _onBackButton() {
    if (!_isCovering) return SynchronousFuture(false);
    _leave();
    return SynchronousFuture(true);
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      ExcludeFocus(excluding: _isCovering, child: widget.child),
      if (_isCovering) Positioned.fill(child: BlockSemantics(child: _cover())),
    ],
  );

  Widget _cover() {
    final method = _method;
    if (_lock.access == AdminAccess.denied) {
      return _Page(
        icon: _lockPath,
        title: '관리 권한이 빠졌어요',
        message: '관리자 명단에 없는 학번이라 관리 화면을 열 수 없어요. 웹 관리자 페이지에서 다시 등록하면 쓸 수 있어요.',
        actionLabel: '내 정보로 가기',
        onAction: _leave,
        onBack: _leave,
      );
    }
    if (_lock.access == AdminAccess.open || method == null) return const _Blank();
    final (title, message) = method == _Method.none
        ? ('휴대폰 암호를 먼저 정해 주세요', '암호가 있어야 관리 화면을 열 수 있어요. 휴대폰 설정에서 정한 뒤 다시 열어 주세요.')
        : _hasFailed
        ? ('본인인지 확인하지 못했어요', '다시 확인하거나 휴대폰 암호로 열 수 있어요.')
        : _isAgain
        ? ('다시 확인할게요', '앱을 나갔다 와서 한 번 더 확인해요. 보던 화면과 적던 글은 그대로 있어요.')
        : ('관리자인지 확인할게요', '관리 화면에서 한 일은 내 이름으로 관리 기록에 남아요.');
    return _Page(
      icon: method.icon,
      title: title,
      message: message,
      actionLabel: _hasFailed ? '다시 확인하기' : method.label,
      onAction: method == _Method.none ? openSecuritySettings : _confirm,
      onBack: _leave,
    );
  }
}

/// 물러나 있거나 무엇을 물을지 정하는 동안 보이는 빈 화면.
class _Blank extends StatelessWidget {
  const _Blank();

  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: AvatarImage(gateFace, size: 64)));
}

class _Page extends StatelessWidget {
  const _Page({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    required this.onBack,
  });

  final String icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    return Scaffold(
      appBar: AppBar(
        // Navigator 바깥이라 이름표를 띄울 곳이 없다. 읽어 주는 이름만 남긴다
        leading: MergeSemantics(
          child: Semantics(
            label: '뒤로',
            child: TooltipVisibility(visible: false, child: AppBackButton(onPressed: onBack)),
          ),
        ),
        titleSpacing: 0,
        title: Text('관리', style: textTheme.headlineSmall),
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(AppSpace.s20),
                          decoration: BoxDecoration(
                            color: colors.bgBrandWeak,
                            borderRadius: BorderRadius.circular(AppRadius.r6),
                          ),
                          child: LineIcon(icon, size: 48, color: colors.fgBrand),
                        ),
                        const SizedBox(height: AppSpace.s24),
                        Semantics(
                          header: true,
                          child: Text(keepWords(title), textAlign: TextAlign.center, style: textTheme.headlineSmall),
                        ),
                        const SizedBox(height: AppSpace.s8),
                        Text(
                          keepWords(message),
                          textAlign: TextAlign.center,
                          style: textTheme.bodyLarge?.copyWith(color: colors.fgMuted, fontWeight: FontWeight.w400),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              AppButton(label: actionLabel, onPressed: onAction),
            ],
          ),
        ),
      ),
    );
  }
}
