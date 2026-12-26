import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/bright_screen.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../me/domain/entities/timetable.dart' show weekdayNames;
import '../../../notice/presentation/notice_labels.dart';
import '../../promotion_providers.dart';
import 'promotion_about.dart';

const _erased = 410;
const _usedOpacity = .45;

/// 당첨한 학생에게만 보이는 기프티콘. 번호나 그림이고, 쓰기 전에는 매장에서 읽기 쉽게 화면을 밝힌다.
class GifticonCard extends ConsumerStatefulWidget {
  const GifticonCard(this.id, {super.key});

  final String id;

  @override
  ConsumerState<GifticonCard> createState() => _GifticonCardState();
}

class _GifticonCardState extends ConsumerState<GifticonCard> {
  /// 방금 바꾼 표시. 바꾸지 않았으면 서버의 값을 쓴다.
  bool? _marked;
  bool _busy = false;

  Future<void> _mark(bool used) async {
    if (_busy) return;
    setState(() => _busy = true);
    final done = await attempt(context, () => ref.read(promotionRepositoryProvider).setGifticonUsed(widget.id, used));
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (done) _marked = used;
    });
    if (done) {
      showNotice(context, used ? '썼다고 표시했어요' : '안 쓴 것으로 되돌렸어요', kind: used ? NoticeKind.done : NoticeKind.undone);
    }
  }

  Future<void> _copy(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (mounted) showNotice(context, '번호를 복사했어요');
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(gifticonProvider(widget.id)), found = async.isReloading ? null : async.value;
    final textTheme = Theme.of(context).textTheme;
    if (found == null) {
      final error = async.isLoading ? null : async.error;
      if (error == null) return const Skeleton(height: 120, radius: AppRadius.r6);
      // 쓸 수 있는 날이 지나 지웠으면 다시 받아도 같다
      if (error is AppException && error.statusCode == _erased) {
        return Text(keepWords(error.message), style: textTheme.bodyMedium);
      }
      return SectionFailed(errorMessageOf(error), onRetry: () => ref.invalidate(gifticonProvider(widget.id)));
    }
    final (:gifticon, :image) = found;
    final isUsed = _marked ?? gifticon.isUsed, code = gifticon.code, until = gifticon.useUntil;
    final card = Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s24),
      decoration: BoxDecoration(
        border: Border.all(color: context.colors.strokeWeak),
        borderRadius: BorderRadius.circular(AppRadius.r6),
      ),
      child: Column(
        spacing: AppSpace.s6,
        children: [
          Text(
            keepWords('${gifticon.prizeName}${isUsed ? ' · 썼어요' : ''}'),
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium,
          ),
          Opacity(
            opacity: isUsed ? _usedOpacity : 1,
            child: code != null
                ? SelectableText(
                    code,
                    textAlign: TextAlign.center,
                    style: textTheme.headlineMedium?.copyWith(
                      letterSpacing: 1,
                      fontWeight: AppFont.extraBold,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  )
                : ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.r3),
                    child: Image.memory(image!, semanticLabel: '${gifticon.prizeName} 그림'),
                  ),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s8,
      children: [
        isUsed ? card : BrightScreen(child: card),
        PromotionFacts([
          if (gifticon.usePlace case final place? when place.isNotEmpty) ('쓸 수 있는 곳', place),
          if (until != null) ('쓸 수 있는 때', '${monthDay(until)} (${weekdayNames[until.weekday % 7]})까지'),
        ]),
        Text(keepWords('나에게만 보여요. 다른 사람이 먼저 쓰면 다시 쓸 수 없으니 보내지 마세요.'), style: textTheme.bodyMedium),
        const SizedBox(height: AppSpace.s4),
        if (code != null) AppButton(label: '번호 복사하기', neutral: true, onPressed: () => _copy(code)),
        AppButton(
          label: isUsed ? '안 쓴 것으로 되돌리기' : '썼다고 표시하기',
          neutral: true,
          onPressed: _busy ? null : () => _mark(!isUsed),
        ),
      ],
    );
  }
}
