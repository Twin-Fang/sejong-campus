import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_snack_bar.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../domain/entities/showcase.dart';
import '../providers/showcase_data_providers.dart';
import '../widgets/showcase_poster.dart';

class ShowcaseDetailPage extends ConsumerWidget {
  const ShowcaseDetailPage({super.key, required this.id, this.ad = false});

  final String id;

  /// 광고 중인 서비스를 눌러 들어왔는지.
  final bool ad;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BackScaffold(
      title: '서비스 소개',
      body: switch (ref.watch(showcaseDetailProvider(id))) {
        AsyncValue(value: final showcase?) => _Detail(showcase: showcase, ad: ad),
        AsyncValue(isLoading: true) => const SkeletonList(),
        AsyncValue(:final error?) => MessageView.error(
          error,
          onRetry: () => ref.invalidate(showcaseDetailProvider(id)),
        ),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.showcase, required this.ad});

  final Showcase showcase;
  final bool ad;

  Future<void> _open(BuildContext context, Future<bool> opening) async {
    if (await opening) return;
    if (context.mounted) showNotice(context, '지금은 열지 못했어요. 잠시 뒤 다시 시도해 주세요.');
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final webUrl = showcase.webUrl, appUrl = showcase.appUrl;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpace.s20),
            children: [
              ShowcasePoster(showcase: showcase, ad: ad),
              const SizedBox(height: AppSpace.s24),
              Text(keepWords(showcase.description), style: textTheme.bodyLarge),
              const SizedBox(height: AppSpace.s24),
              Text(showcaseDisclaimer, style: textTheme.bodyMedium),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s20),
          child: Column(
            spacing: AppSpace.s8,
            children: [
              if (webUrl != null) AppButton(label: '웹에서 열기', onPressed: () => _open(context, openWebLink(webUrl))),
              if (appUrl != null)
                AppButton(
                  label: '앱 보러 가기',
                  neutral: webUrl != null,
                  onPressed: () => _open(context, openOutsideApp(appUrl)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
