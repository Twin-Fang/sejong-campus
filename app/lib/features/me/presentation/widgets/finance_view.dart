import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../classroom/presentation/providers/classroom_data_providers.dart';
import '../../../classroom/presentation/widgets/school_connect_view.dart';
import '../../domain/entities/school_record.dart';
import '../providers/me_data_providers.dart';
import 'detail_layout.dart';
import 'score_bar.dart';

String _won(int value) => '${commaText(value)}원';

/// 학기마다의 등록금과 장학금. 저장하지 않아서 열 때마다 학교에서 받는다.
class FinanceView extends ConsumerWidget {
  const FinanceView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(financeProvider);
    void reload() => ref.invalidate(financeProvider);
    if (!async.isLoading && isSchoolDisconnected(async.error)) return SchoolConnectView(onConnected: reload);
    final finance = currentOf(async);
    if (finance == null) return DetailPending(async: async, onRetry: reload);
    final textTheme = Theme.of(context).textTheme;
    final semesters = finance.semesters;
    if (semesters.isEmpty) {
      return const DetailLayout(children: [MutedText('등록금을 내거나 장학금을 받으면 여기에 보여요.')]);
    }
    final paid = semesters.fold(0, (sum, semester) => sum + (semester.payment?.paid ?? 0));
    return DetailLayout(
      children: [
        _Total(label: '지금까지 받은 장학금', value: finance.scholarshipTotal, highlight: true),
        const SizedBox(height: AppSpace.s16),
        _Total(label: '지금까지 낸 등록금', value: paid),
        const SizedBox(height: AppSpace.s32),
        Text('학기별 내역', style: textTheme.titleLarge),
        const SizedBox(height: AppSpace.s4),
        for (final (index, semester) in semesters.indexed) ...[
          _Semester(semester: semester, open: index == 0),
          const Divider(),
        ],
        const SizedBox(height: AppSpace.s16),
        const MutedText('학사정보시스템에서 바로 받아 보여 드리고 저장하지 않아요.'),
      ],
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.label, required this.value, this.highlight = false});

  final String label;
  final int value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: textTheme.bodyMedium),
          Text(
            _won(value),
            style: textTheme.headlineMedium?.copyWith(color: highlight ? context.colors.fgBrand : null),
          ),
        ],
      ),
    );
  }
}

class _Semester extends StatelessWidget {
  const _Semester({required this.semester, required this.open});

  final FinanceSemester semester;
  final bool open;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (:term, :payment, :scholarships) = semester;
    final received = scholarships.fold(0, (sum, scholarship) => sum + scholarship.amount);
    final covered = payment == null || payment.tuition <= 0 ? 0.0 : payment.deducted / payment.tuition;
    return ExpansionTile(
      initiallyExpanded: open,
      tilePadding: const EdgeInsets.symmetric(vertical: AppSpace.s6),
      childrenPadding: const EdgeInsets.only(bottom: AppSpace.s16),
      shape: const Border(),
      collapsedShape: const Border(),
      title: Text('${term.year}년 ${term.name}', style: textTheme.titleLarge),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s6,
        children: [
          Wrap(
            spacing: AppSpace.s12,
            children: [
              if (payment != null) Text('낸 돈 ${_won(payment.paid)}', style: textTheme.bodyMedium),
              if (received > 0)
                Text(
                  '장학금 ${_won(received)}',
                  style: textTheme.bodyMedium?.copyWith(color: context.colors.fgBrand, fontWeight: FontWeight.w700),
                ),
            ],
          ),
          if (covered > 0) ScoreBar(value: covered, label: '등록금 가운데 장학금으로 낸 만큼'),
        ],
      ),
      children: [
        if (payment != null) ...[
          _Amount(label: '등록금', value: _won(payment.tuition)),
          if (payment.deducted > 0) _Amount(label: '장학금으로 미리 뺀 돈', value: '−${_won(payment.deducted)}'),
          if (payment.billed != payment.paid) _Amount(label: '고지서에 적힌 돈', value: _won(payment.billed)),
          _Amount(label: '낸 돈', value: _won(payment.paid), total: true),
        ],
        if (scholarships.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s12),
          Align(
            alignment: Alignment.centerLeft,
            child: Text('받은 장학금', style: textTheme.bodyMedium),
          ),
          for (final scholarship in scholarships) _scholarship(context, scholarship),
        ],
      ],
    );
  }

  Widget _scholarship(BuildContext context, Scholarship scholarship) {
    final textTheme = Theme.of(context).textTheme;
    final paidOn = scholarship.paidOn;
    final about = [
      scholarship.source,
      scholarship.method,
      if (paidOn != null) '${paidOn.year}년 ${paidOn.month}월 ${paidOn.day}일',
    ].where((text) => text.isNotEmpty).join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
      child: MergeSemantics(
        child: Row(
          spacing: AppSpace.s12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(scholarship.name, style: textTheme.bodyLarge),
                  Text(about, style: textTheme.bodyMedium),
                ],
              ),
            ),
            Text(_won(scholarship.amount), style: textTheme.titleLarge),
          ],
        ),
      ),
    );
  }
}

class _Amount extends StatelessWidget {
  const _Amount({required this.label, required this.value, this.total = false});

  final String label;
  final String value;
  final bool total;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final style = total ? textTheme.titleLarge : textTheme.bodyLarge;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s6),
      child: MergeSemantics(
        child: Row(
          spacing: AppSpace.s12,
          children: [
            Expanded(child: Text(label, style: total ? style : textTheme.bodyMedium)),
            Text(value, style: style),
          ],
        ),
      ),
    );
  }
}
