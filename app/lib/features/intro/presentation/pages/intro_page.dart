import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/push/push_device.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../widgets/gate_zoom.dart';
import '../widgets/intro_art.dart';
import '../widgets/intro_finale.dart';
import '../widgets/intro_scenes.dart';

// SEJONG의 글자마다 한 장: (영어 낱말, 한 줄, 그림, 그림판 크기)
const _pages = [
  ('Search', '공지, 물어보세요', AskScene(), sceneSize),
  ('Easy', '시간표가 쉬워져요', TimetableScene(), sceneSize),
  ('Join', '같이 해요', JoinScene(), sceneSize),
  ('Open', '사고팔고, 같이 먹어요', MarketScene(), sceneSize),
  ('Network', '저장하면 이어져요', BrainScene(), brainSceneSize),
  ('Gotcha', '마감 전에 알려 드릴까요?', AlarmScene(), sceneSize),
];

/// 알림을 묻는 장.
const _alarm = 5;

const _wordHeight = 88.0;

/// 처음 켤 때 보고, 설정에서 다시 볼 수 있는 소개. 건너뛰어도 알림 안내는 보여 준다. 마지막 장에서 정문을 지나 홈으로 간다.
class IntroPage extends ConsumerStatefulWidget {
  const IntroPage({super.key});

  @override
  ConsumerState<IntroPage> createState() => _IntroPageState();
}

class _IntroPageState extends ConsumerState<IntroPage> {
  final _controller = PageController();
  final _finale = GlobalKey<IntroFinaleState>();
  int _index = 0;
  bool _busy = false;

  /// 들어가는 중. 위의 점과 아래 버튼이 사라진다.
  bool _leaving = false;

  bool get _isLast => _index == _pages.length;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _show(int index) {
    if (AppMotion.of(context, AppMotion.normal) == Duration.zero) {
      _controller.jumpToPage(index);
    } else {
      _controller.animateToPage(index, duration: AppMotion.normal, curve: AppMotion.standard);
    }
  }

  Future<void> _allowAlarm() async {
    setState(() => _busy = true);
    await ref.read(pushDeviceProvider).askPermission();
    if (!mounted) return;
    setState(() => _busy = false);
    _show(_pages.length);
  }

  /// 들어가는 동안 [child]를 서서히 지운다.
  Widget _fade(Widget child) =>
      AnimatedOpacity(opacity: _leaving ? 0 : 1, duration: AppMotion.of(context, AppMotion.slow), child: child);

  Future<void> _enter() async {
    if (_leaving) return;
    setState(() => _leaving = true);
    final still = AppMotion.of(context, AppMotion.gateZoom) == Duration.zero;
    final gate = still ? null : await _finale.currentState?.enter();
    if (!mounted) return;
    ref.read(appSettingsProvider).finishIntro();
    gateZoom.value = gate;
    context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final isAlarm = _index == _alarm;
    return Scaffold(
      body: AbsorbPointer(
        absorbing: _leaving,
        child: SafeArea(
          child: Column(
            children: [
              _fade(
                SizedBox(
                  height: kToolbarHeight,
                  // 점은 가운데에 두고, 링크는 남은 자리보다 크면 줄어든다
                  child: Row(
                    children: [
                      const Spacer(),
                      Semantics(
                        label: '${_pages.length + 1}장 가운데 ${_index + 1}번째',
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: AppSpace.s6,
                          children: [
                            for (var i = 0; i <= _pages.length; i++)
                              AnimatedContainer(
                                duration: AppMotion.of(context, AppMotion.fast),
                                width: i == _index ? AppSpace.s20 : AppSpace.s6,
                                height: AppSpace.s6,
                                decoration: ShapeDecoration(
                                  color: i == _index ? colors.fgNeutral : colors.fgPlaceholder,
                                  shape: const StadiumBorder(),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: _isLast
                            ? const SizedBox.shrink()
                            : Padding(
                                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8),
                                child: FittedBox(
                                  alignment: Alignment.centerRight,
                                  fit: BoxFit.scaleDown,
                                  child: AppLinkButton(
                                    label: isAlarm ? '나중에 하기' : '건너뛰기',
                                    onPressed: _busy ? null : () => _show(isAlarm ? _pages.length : _alarm),
                                  ),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _controller,
                  onPageChanged: (index) => setState(() => _index = index),
                  children: [
                    for (final (word, title, scene, size) in _pages)
                      Column(
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpace.s20,
                                AppSpace.s28,
                                AppSpace.s20,
                                AppSpace.s12,
                              ),
                              // 화면 조각은 그림이라 누를 수 없고 글자 크기를 따르지 않는다. 낭독기에는 아래 글을 읽는다
                              child: ExcludeSemantics(
                                child: IgnorePointer(
                                  child: MediaQuery.withNoTextScaling(
                                    child: FittedBox(
                                      alignment: Alignment.bottomCenter,
                                      child: SizedBox.fromSize(size: size, child: scene),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          _Word(word),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s4, AppSpace.s20, AppSpace.s12),
                            child: Text(
                              keepWords(title),
                              textAlign: TextAlign.center,
                              style: textTheme.titleLarge?.copyWith(fontWeight: AppFont.extraBold),
                            ),
                          ),
                        ],
                      ),
                    IntroFinale(key: _finale),
                  ],
                ),
              ),
              // 하단 내비게이션 바(SafeArea) 위로 더 띄운다
              _fade(
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s24),
                  child: AppButton(
                    label: _isLast ? '들어가기' : (isAlarm ? '알림 받기' : '다음'),
                    onPressed: _busy ? null : (_isLast ? _enter : (isAlarm ? _allowAlarm : () => _show(_index + 1))),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 첫 글자 자리에 SEJONG의 캐릭터가 오는 영어 낱말.
class _Word extends StatelessWidget {
  const _Word(this.word);

  final String word;

  @override
  Widget build(BuildContext context) => Semantics(
    label: word,
    excludeSemantics: true,
    child: MediaQuery.withNoTextScaling(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: AppSpace.s4,
          children: [
            LetterArt(word[0], height: _wordHeight),
            Text(
              word.substring(1),
              style: Theme.of(context).textTheme.headlineLarge
                  ?.copyWith(fontSize: AppFont.s68, fontWeight: AppFont.black, height: 1, letterSpacing: -2),
            ),
          ],
        ),
      ),
    ),
  );
}
