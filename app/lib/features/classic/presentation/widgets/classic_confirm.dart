import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/widgets/auth_layout.dart';
import '../../../auth/presentation/widgets/step_bar.dart';
import '../../../classroom/presentation/providers/classroom_data_providers.dart';
import '../../../classroom/presentation/widgets/reservation_parts.dart';
import '../../classic_providers.dart';
import '../../domain/entities/classic.dart';
import '../classic_labels.dart';

/// 고른 것을 확인하고 예약한다. [onLeave]는 예약했거나 결과를 확인하러 현황으로 돌아갈 때 부른다.
class ClassicConfirm extends ConsumerStatefulWidget {
  const ClassicConfirm({
    super.key,
    required this.book,
    required this.exam,
    required this.onLeave,
    required this.onFull,
    required this.onDisconnected,
  });

  final ClassicBook book;
  final ClassicExam exam;
  final VoidCallback onLeave;
  final VoidCallback onFull;
  final VoidCallback onDisconnected;

  @override
  ConsumerState<ClassicConfirm> createState() => _ClassicConfirmState();
}

class _ClassicConfirmState extends ConsumerState<ClassicConfirm> {
  bool _busy = false;
  Object? _error;

  Future<void> _reserve() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(classicRepositoryProvider).reserve(widget.book, widget.exam);
      if (!mounted) return;
      showNotice(context, '시험을 예약했어요');
      widget.onLeave();
    } catch (error) {
      if (!mounted) return;
      if (isSchoolDisconnected(error)) return widget.onDisconnected();
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  Widget _action() {
    final error = _error;
    final status = error is AppException ? error.statusCode : null;
    // 서버가 예약 전에 막은 것이 분명할 때만 다시 예약하게 한다. 아니면 두 번 예약될 수 있다
    if (error != null && (status == null || status >= 500)) {
      return AppButton(label: '내 예약 확인하기', onPressed: widget.onLeave);
    }
    if (error is AppException && error.reason == 'EXAM_FULL') {
      return AppButton(label: '다른 시간 고르기', onPressed: widget.onFull);
    }
    return AppButton(label: _busy ? '예약하고 있어요' : '예약하기', onPressed: _busy ? null : _reserve);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final brand = context.colors.fgBrand;
    final book = widget.book, exam = widget.exam, error = _error;
    final lastChance = book.state == BookState.retry;
    return AuthLayout(
      footer: [
        if (error != null)
          Semantics(
            liveRegion: true,
            child: Text(keepWords(errorMessageOf(error)), style: textTheme.bodyLarge?.copyWith(color: brand)),
          ),
        _action(),
      ],
      children: [
        const StepBar(step: 3, total: 3),
        const SizedBox(height: AppSpace.s20),
        Text(keepWords('이대로 예약할까요?'), style: textTheme.headlineMedium),
        const SizedBox(height: AppSpace.s12),
        InfoRows([
          ('책', book.title),
          ('영역', book.area),
          ('시간', '${dateLabel(exam.date)} ${exam.start}'),
          ('장소', exam.place),
        ]),
        const SizedBox(height: AppSpace.s24),
        Text(keepWords('예약하기 전에 알아 두세요'), style: textTheme.titleLarge),
        const SizedBox(height: AppSpace.s8),
        for (final (i, note) in [
          lastChance ? '이 책은 이번이 마지막 기회예요.' : '이 책은 두 번까지 볼 수 있어요.',
          '시험을 보지 않으면 기회가 한 번 줄고, 한 달 동안 예약할 수 없어요.',
          '10문제를 10분 동안 풀고, 50점부터 합격이에요.',
          '예약은 일주일에 한 번 할 수 있고, 시험 전날까지 취소할 수 있어요.',
          '신분증을 꼭 가져가세요. ${exam.start}부터는 들어갈 수 없어요.',
        ].indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s4),
            child: Text(
              keepWords('· $note'),
              style: i == 0 && lastChance ? textTheme.bodyLarge?.copyWith(color: brand) : textTheme.bodyMedium,
            ),
          ),
      ],
    );
  }
}
