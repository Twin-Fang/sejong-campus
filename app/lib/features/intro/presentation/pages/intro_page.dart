import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/push/push_device.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../widgets/previews.dart';

const _pages = [
  ('놓치기 쉬운 공지를 챙겨 드려요', '학교 곳곳에 흩어진 공지와 행사를 한곳에서 봐요.', NoticePreview()),
  ('물어보면 출처와 함께 답해요', '공지를 하나씩 찾아보지 않아도 돼요.', AskPreview()),
  ('캠퍼스와 내 관심을 한눈에 봐요', '지도에서 행사를 찾고, 저장한 공지를 이어 봐요.', KnowledgePreview()),
  ('마감 전에 알려 드릴까요?', '저장한 공지의 마감과 관심 있는 소식을 알림으로 보내 드려요. 설정에서 언제든 끌 수 있어요.', AlarmPreview()),
];

/// 처음 한 번만 보는 소개 세 장과 알림 안내. 건너뛰어도 알림 안내는 보여 준다.
class IntroPage extends ConsumerStatefulWidget {
  const IntroPage({super.key});

  @override
  ConsumerState<IntroPage> createState() => _IntroPageState();
}

class _IntroPageState extends ConsumerState<IntroPage> {
  final _controller = PageController();
  int _index = 0;
  bool _busy = false;

  bool get _isLast => _index == _pages.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _show(int index) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToPage(index);
    } else {
      _controller.animateToPage(index, duration: AppMotion.normal, curve: AppMotion.standard);
    }
  }

  Future<void> _allowAlarm() async {
    setState(() => _busy = true);
    await ref.read(pushDeviceProvider).askPermission();
    if (mounted) _finish();
  }

  void _finish() {
    ref.read(appSettingsProvider).finishIntro();
    context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (index) => setState(() => _index = index),
                children: [
                  for (final (title, message, preview) in _pages)
                    ListView(
                      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s40, AppSpace.s20, AppSpace.s20),
                      children: [
                        Text(keepWords(title), style: textTheme.headlineMedium),
                        const SizedBox(height: AppSpace.s8),
                        Text(keepWords(message), style: textTheme.bodyMedium),
                        const SizedBox(height: AppSpace.s40),
                        preview,
                      ],
                    ),
                ],
              ),
            ),
            Semantics(
              label: '${_pages.length}장 가운데 ${_index + 1}번째',
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: AppSpace.s6,
                children: [
                  for (var i = 0; i < _pages.length; i++)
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
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s20, AppSpace.s20, AppSpace.s8),
              child: Column(
                spacing: AppSpace.s4,
                children: [
                  AppButton(
                    label: _isLast ? '알림 받기' : '다음',
                    onPressed: _busy ? null : (_isLast ? _allowAlarm : () => _show(_index + 1)),
                  ),
                  AppLinkButton(
                    label: _isLast ? '나중에 하기' : '건너뛰기',
                    onPressed: _busy ? null : (_isLast ? _finish : () => _show(_pages.length - 1)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
