import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../domain/entities/market_community.dart';
import '../../market_providers.dart';
import '../providers/market_data_providers.dart';
import 'content_menu.dart';

/// 판매 글은 커뮤니티 글이라 커뮤니티 이용에 동의해야 볼 수 있다. 동의했으면 [builder]의 화면을 보인다.
class MarketGate extends ConsumerWidget {
  const MarketGate({super.key, required this.builder});

  final Widget Function(MarketSeller seller) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seller = ref.watch(marketSellerProvider);
    // 로그인이 바뀐 직후에는 앞 학생의 값을 보이지 않는다
    if (seller.hasValue && !seller.isReloading) {
      final value = seller.requireValue;
      return value.consented ? builder(value) : _ConsentPage(seller: value);
    }
    return BackScaffold(
      title: '책 장터',
      body: seller.hasError && !seller.isLoading
          ? MessageView.error(seller.error!, onRetry: () => ref.invalidate(marketSellerProvider))
          : const SkeletonList(row: SkeletonRow(leading: 88, lines: [.8, .6, .3, .45])),
    );
  }
}

class _ConsentPage extends ConsumerStatefulWidget {
  const _ConsentPage({required this.seller});

  final MarketSeller seller;

  @override
  ConsumerState<_ConsentPage> createState() => _ConsentPageState();
}

class _ConsentPageState extends ConsumerState<_ConsentPage> {
  var _sending = false;

  Future<void> _agree() async {
    setState(() => _sending = true);
    final agreed = await attempt(context, ref.read(marketRepositoryProvider).consent);
    if (!mounted) return;
    if (agreed) {
      ref.invalidate(marketSellerProvider);
    } else {
      setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final seller = widget.seller;
    final rules = [
      ('이름은 글마다 골라요', '익명, 반익명, 이름 공개 중에서 골라요. 반익명은 ‘${seller.labelFor(AuthorDisplay.partial)}’처럼 보여요.'),
      (
        '전체 학번은 보여 주지 않아요',
        seller.admissionYear.isEmpty ? '다른 학생에게는 학과와 이름만 보여요.' : '다른 학생에게는 ‘${seller.admissionYear}학번’처럼 입학 연도만 보여요.',
      ),
      ('익명은 이름을 숨기는 기능이에요', '다른 학생에게 내 이름과 학번이 보이지 않아요.'),
      ('서로 지켜 주세요', '욕설, 광고, 남의 개인정보가 있는 글은 숨기고, 되풀이하면 한동안 글을 쓸 수 없어요.'),
    ];
    return BackScaffold(
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpace.s20),
              children: [
                Text(keepWords('세종대 학생만 쓰는 커뮤니티예요'), style: textTheme.headlineMedium),
                for (final (title, detail) in rules) ...[
                  const SizedBox(height: AppSpace.s24),
                  Text(keepWords(title), style: textTheme.bodyLarge),
                  const SizedBox(height: AppSpace.s4),
                  Text(keepWords(detail), style: textTheme.bodyMedium),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppButton(label: '동의하고 시작하기', onPressed: _sending ? null : _agree),
                AppLinkButton(label: '동의하지 않고 나가기', onPressed: () => context.go('/')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
