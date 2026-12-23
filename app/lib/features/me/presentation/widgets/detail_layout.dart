import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/presentation/widgets/auth_layout.dart';

const _backPath = 'M19 12H5M11 6l-6 6 6 6';

/// 보여도 되는 값. 로그인이 바뀌어 다시 읽는 중이면 앞 학생의 값이라 비운다.
T? currentOf<T>(AsyncValue<T?> async) => async.isReloading ? null : async.value;

/// 내 정보에서 한 줄을 눌러 연 화면. 내용은 위에서 스크롤하고 [footer]는 화면 아래에 둔다.
class DetailLayout extends StatelessWidget {
  const DetailLayout({
    super.key,
    required this.title,
    required this.onBack,
    required this.children,
    this.footer = const [],
  });

  final String title;
  final VoidCallback onBack;
  final List<Widget> children;
  final List<Widget> footer;

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      header: Row(
        spacing: AppSpace.s4,
        children: [
          // 누르는 자리의 여백만큼 당겨 화살표를 본문 왼쪽 끝에 맞춘다
          Transform.translate(
            offset: const Offset(-AppSpace.s12, 0),
            child: IconButton(tooltip: '뒤로', onPressed: onBack, icon: const LineIcon(_backPath)),
          ),
          Expanded(
            child: Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
          ),
        ],
      ),
      footer: footer,
      children: children,
    );
  }
}

/// 값이 아직 없는 화면: 받는 중이면 뼈대, 실패했으면 까닭과 아래의 "다시 시도하기".
class DetailPending extends StatelessWidget {
  const DetailPending({
    super.key,
    required this.title,
    required this.onBack,
    required this.async,
    required this.onRetry,
  });

  final String title;
  final VoidCallback onBack;
  final AsyncValue<Object?> async;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final failed = async.hasError && !async.isLoading;
    return DetailLayout(
      title: title,
      onBack: onBack,
      footer: [if (failed) AppButton(label: '다시 시도하기', onPressed: onRetry)],
      children: failed
          ? [const SizedBox(height: AppSpace.s32), MutedText(errorMessageOf(async.error!), center: true)]
          : const [
              Skeleton(height: 24),
              SizedBox(height: AppSpace.s12),
              Skeleton(height: 80),
              SizedBox(height: AppSpace.s12),
              Skeleton(),
            ],
    );
  }
}

/// 곁의 설명 글.
class MutedText extends StatelessWidget {
  const MutedText(this.text, {super.key, this.center = false});

  final String text;
  final bool center;

  @override
  Widget build(BuildContext context) => Text(
    keepWords(text),
    textAlign: center ? TextAlign.center : TextAlign.start,
    style: Theme.of(context).textTheme.bodyMedium,
  );
}

/// 덩어리를 나누는 굵은 선.
class SectionGap extends StatelessWidget {
  const SectionGap({super.key});

  @override
  Widget build(BuildContext context) => Container(height: 8, color: context.colors.bgNeutralWeak);
}

/// 큰 숫자를 나란히 보인다. 이름표가 위에 있다.
class BigNumbers extends StatelessWidget {
  const BigNumbers(this.items, {super.key});

  final List<({String label, String value})> items;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final item in items)
          Expanded(
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.label, style: textTheme.bodyMedium),
                  Text(item.value, style: textTheme.headlineMedium),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
