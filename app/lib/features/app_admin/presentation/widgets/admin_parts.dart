import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../data/repositories/admin_repository.dart' show notAdminReason;
import '../../domain/entities/admin.dart';

const checkPath = 'M5 12.5l4.5 4.5L19 7.5';
const stopPath = 'M12 4a8 8 0 1 0 0 16a8 8 0 1 0 0-16M12 8v4.5M12 15.8v.1';

const _side = EdgeInsets.symmetric(horizontal: AppSpace.s20);

/// 나란히 두면 글이 끊길 만큼 글자를 크게 쓰는지.
bool isLargeText(BuildContext context) => MediaQuery.textScalerOf(context).scale(1) > 1.3;

/// 본인을 확인하기 전에는 관리 화면을 만들지 않는다. 확인한 뒤에 다시 잠겨도 적던 글이 남게 화면은 그대로 둔다.
Widget adminPage(Listenable lock, bool Function() wasOpened, Widget page) =>
    ListenableBuilder(listenable: lock, builder: (_, _) => wasOpened() ? page : const Scaffold());

/// 내용은 위에서 스크롤하고 버튼은 화면 아래에 두는 관리 화면의 틀.
class AdminScaffold extends StatelessWidget {
  const AdminScaffold({
    super.key,
    required this.title,
    required this.children,
    this.footer = const [],
    this.actions,
    this.onBack,
    this.onRefresh,
  });

  final String title;
  final List<Widget> children;
  final List<Widget> footer;
  final List<Widget>? actions;
  final VoidCallback? onBack;

  /// 당겨서 새로 받을 수 있는 화면에만 있다.
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    // 글자를 크게 쓰면 버튼과 안내가 화면을 다 덮어, 내용의 끝에 이어 둔다
    final isPinned = !isLargeText(context) && footer.isNotEmpty;
    const padding = EdgeInsets.only(top: AppSpace.s8, bottom: AppSpace.s24);
    const dismiss = ScrollViewKeyboardDismissBehavior.onDrag;
    final rows = [...children, if (!isPinned && footer.isNotEmpty) _footer()];
    return BackScaffold(
      title: title,
      actions: actions,
      onBack: onBack,
      body: Column(
        children: [
          Expanded(
            child: onRefresh == null
                ? ListView(padding: padding, keyboardDismissBehavior: dismiss, children: rows)
                : AppRefreshView.list(
                    onRefresh: onRefresh!,
                    padding: padding,
                    keyboardDismissBehavior: dismiss,
                    children: rows,
                  ),
          ),
          if (isPinned) _footer(),
        ],
      ),
    );
  }

  Widget _footer() => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, AppSpace.s12),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpace.s12, children: footer),
  );
}

/// 값을 받는 중이거나 받지 못했을 때의 화면. 앞서 받은 값이 있으면 [builder]가 그대로 보인다.
class AdminLoader<T> extends ConsumerWidget {
  const AdminLoader({
    super.key,
    required this.title,
    required this.value,
    required this.onRetry,
    required this.builder,
    this.skeleton = const SkeletonList(),
  });

  final String title;
  final AsyncValue<T> value;
  final VoidCallback onRetry;
  final Widget Function(T value) builder;
  final Widget skeleton;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (value.value case final found?) return builder(found);
    return BackScaffold(
      title: title,
      body: value.hasError && !value.isLoading ? MessageView.error(value.error!, onRetry: onRetry) : skeleton,
    );
  }
}

/// 버튼을 두 번 눌러도 한 번만 보내고, 실패하면 까닭을 알린다.
mixin AdminAction<W extends ConsumerStatefulWidget> on ConsumerState<W> {
  bool isBusy = false;

  /// 됐는지를 돌려준다. 실패한 까닭은 [onError]가 함께 받는다.
  Future<bool> run(Future<void> Function() action, {void Function(AppException error)? onError}) async {
    if (isBusy) return false;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => isBusy = true);
    try {
      await action();
      AppHaptics.success();
      return true;
    } catch (error) {
      AppHaptics.error();
      // 권한이 빠졌으면 화면을 덮는 안내가 까닭을 알린다
      final isDenied = error is AppException && error.reason == notAdminReason;
      if (mounted && !isDenied) showErrorNotice(context, errorMessageOf(error));
      if (error is AppException) onError?.call(error);
      return false;
    } finally {
      if (mounted) setState(() => isBusy = false);
    }
  }
}

/// 구역의 이름.
class AdminHeading extends StatelessWidget {
  const AdminHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s16, AppSpace.s20, AppSpace.s4),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold)),
    ),
  );
}

/// 곁의 설명 글.
class AdminNote extends StatelessWidget {
  const AdminNote(this.text, {super.key, this.isStrong = false});

  final String text;
  final bool isStrong;

  @override
  Widget build(BuildContext context) => Padding(
    padding: _side.copyWith(top: AppSpace.s8, bottom: AppSpace.s4),
    child: Text(
      keepWords(text),
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: isStrong ? context.colors.fgNeutral : null),
    ),
  );
}

/// 학생이 쓴 글.
class AdminQuote extends StatelessWidget {
  const AdminQuote(this.text, {super.key, this.isStrong = false});

  final String text;
  final bool isStrong;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: _side.copyWith(top: AppSpace.s4, bottom: AppSpace.s8),
      // 고를 수 있는 글은 낱말 가운데에서 줄이 바뀌어, 짧고 큰 글은 고르지 못하게 둔다
      child: isStrong
          ? Text(keepWords(text), style: textTheme.titleLarge)
          : SelectableText(text, style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.regular)),
    );
  }
}

typedef Fact = ({String label, String value, String note});

/// 이름표와 값이 나란한 줄들. 글자를 크게 쓰면 위아래로 놓는다.
class AdminFacts extends StatelessWidget {
  const AdminFacts(this.facts, {super.key});

  final List<Fact> facts;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final large = isLargeText(context);
    return Padding(
      padding: _side,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, fact) in facts.indexed) ...[
            if (index > 0) const Divider(),
            MergeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
                child: Flex(
                  direction: large ? Axis.vertical : Axis.horizontal,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: large ? AppSpace.s2 : AppSpace.s16,
                  children: [
                    Text(fact.label, style: textTheme.bodyMedium?.copyWith(fontSize: AppFont.s15)),
                    Flexible(
                      flex: large ? 0 : 1,
                      child: Align(
                        alignment: large ? Alignment.centerLeft : Alignment.centerRight,
                        heightFactor: 1,
                        child: Column(
                          crossAxisAlignment: large ? CrossAxisAlignment.start : CrossAxisAlignment.end,
                          children: [
                            Text(
                              keepWords(fact.value),
                              textAlign: large ? TextAlign.start : TextAlign.end,
                              style: textTheme.bodyLarge,
                            ),
                            if (fact.note.isNotEmpty)
                              Text(
                                keepWords(fact.note),
                                textAlign: large ? TextAlign.start : TextAlign.end,
                                style: textTheme.bodyMedium,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

Fact personFact(String label, AdminPerson? person, [String note = '']) => (
  label: label,
  value: person == null ? '탈퇴한 학생' : '${person.name} · ${person.studentId}',
  note: [?person?.major, if (note.isNotEmpty) note].join(' · '),
);

/// 버튼 위에서 바꾸면 무슨 일이 생기는지 미리 알린다.
class EffectNote extends StatelessWidget {
  const EffectNote(this.text, {super.key, this.lead, this.isSafe = false});

  /// 굵게 먼저 읽히는 말.
  final String? lead;
  final String text;
  final bool isSafe;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.fgNeutral, fontSize: AppFont.s15);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.s8,
      children: [
        LineIcon(isSafe ? checkPath : stopPath, size: 20, color: isSafe ? colors.fgPositive : colors.fgCritical),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (lead case final lead?) Text(keepWords(lead), style: style?.copyWith(fontWeight: AppFont.bold)),
              Text(keepWords(text), style: style),
            ],
          ),
        ),
      ],
    );
  }
}

/// 나란한 두 버튼. 글자를 크게 쓰면 위아래로 놓는다.
class ButtonPair extends StatelessWidget {
  const ButtonPair({super.key, required this.side, required this.main});

  final AppButton side;
  final AppButton main;

  @override
  Widget build(BuildContext context) {
    if (isLargeText(context)) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpace.s8, children: [main, side]);
    }
    return Row(
      spacing: AppSpace.s8,
      children: [
        Expanded(flex: 2, child: side),
        Expanded(flex: 3, child: main),
      ],
    );
  }
}

/// 문의, 신고, 신청 목록의 한 줄.
class AdminItem extends StatelessWidget {
  const AdminItem({super.key, required this.title, required this.about, required this.tail, required this.onTap});

  final String title;
  final String about;
  final String tail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s4,
              children: [
                Text(keepWords(title), maxLines: 2, overflow: TextOverflow.ellipsis, style: textTheme.bodyLarge),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: AppSpace.s12,
                  children: [
                    Text(about, style: textTheme.bodyMedium),
                    if (tail.isNotEmpty) Text(tail, style: textTheme.bodyMedium),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 지금 상태를 크게 알리는 칸. [isAlarm]이면 학생이 앱을 쓰지 못하는 때다.
class StatusBox extends StatelessWidget {
  const StatusBox({super.key, required this.label, required this.title, this.note, this.isAlarm = false, this.action});

  final String label;
  final String title;
  final String? note;
  final bool isAlarm;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      margin: _side.copyWith(top: AppSpace.s8, bottom: AppSpace.s8),
      padding: const EdgeInsets.all(AppSpace.s20),
      decoration: BoxDecoration(
        color: isAlarm ? colors.bgCriticalWeak : colors.bgNeutralWeak,
        borderRadius: BorderRadius.circular(AppRadius.r4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s4,
        children: [
          Text(
            label,
            style: textTheme.bodyMedium?.copyWith(
              fontWeight: AppFont.bold,
              color: isAlarm ? colors.fgBrand : colors.fgMuted,
            ),
          ),
          Text(keepWords(title), style: textTheme.titleLarge),
          if (note case final note?) Text(keepWords(note), style: textTheme.bodyMedium),
          if (action case final action?)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s12),
              child: action,
            ),
        ],
      ),
    );
  }
}

/// 서울 시각으로: "오늘 14:02", "어제 09:30", "12월 24일 18:00".
String pastText(DateTime at) => daysLeft(seoulTime(at)) == -1 ? '어제 ${clockText(at)}' : whenText(at);

/// "12월 26일 15시 20분". 이미 서울 시각인 값을 적는다.
String longTime(DateTime seoul) => '${monthDay(seoul)} ${seoul.hour}시${seoul.minute == 0 ? '' : ' ${seoul.minute}분'}';
