import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/leave_guard.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../domain/entities/exam.dart';
import '../../exam_providers.dart';
import '../widgets/exam_tile.dart';

const _typing = Duration(milliseconds: 300);
const _minQuery = 2;

/// 저작권 삭제 요청. 학교 계정이 없는 저작권자도 쓰도록 로그인하지 않아도 열린다.
class TakedownPage extends ConsumerStatefulWidget {
  const TakedownPage({super.key});

  @override
  ConsumerState<TakedownPage> createState() => _TakedownPageState();
}

class _TakedownPageState extends ConsumerState<TakedownPage> {
  final _query = TextEditingController();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _reason = TextEditingController();
  Timer? _debounce;
  List<Exam>? _found;
  Exam? _picked;
  bool _busy = false;
  bool _done = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    _name.dispose();
    _email.dispose();
    _reason.dispose();
    super.dispose();
  }

  void _search(String text) {
    _debounce?.cancel();
    final query = text.trim();
    setState(() => _found = null);
    if (query.length < _minQuery) return;
    _debounce = Timer(_typing, () async {
      try {
        final rows = await ref.read(examRepositoryProvider).findTakedownTargets(query);
        // 그 사이에 글이 바뀌었으면 앞의 답은 버린다
        if (mounted && _query.text.trim() == query) setState(() => _found = rows);
      } catch (error) {
        if (mounted) showErrorNotice(context, errorMessageOf(error));
      }
    });
  }

  Future<void> _submit(Exam picked) async {
    setState(() => _busy = true);
    try {
      await ref
          .read(examRepositoryProvider)
          .requestTakedown(
            materialId: picked.id,
            name: _name.text.trim(),
            email: _email.text.trim(),
            reason: _reason.text.trim(),
          );
      if (mounted) setState(() => _done = true);
    } catch (error) {
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final picked = _picked;
    return BackScaffold(
      title: '저작권 삭제 요청',
      onBack: picked != null && !_done ? () => setState(() => _picked = null) : null,
      body: _done
          ? MessageView(
              title: '요청을 받았어요',
              message: '자료를 바로 숨겼어요. 산 학생도 더는 받을 수 없어요. 확인한 뒤 적어 주신 이메일로 결과를 알려 드려요.',
              actionLabel: '홈으로 가기',
              onAction: () => context.go('/'),
            )
          : picked == null
          // 자료를 고르고 돌아와도 적은 것은 남아 있어, 화면을 나갈 때만 묻는다
          ? LeaveGuard(
              isChanged: () => [_name, _email, _reason].any((field) => field.text.trim().isNotEmpty),
              child: _targets(),
            )
          : _form(picked),
    );
  }

  Widget _targets() {
    final textTheme = Theme.of(context).textTheme;
    final found = _found;
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpace.s20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.s12,
            children: [
              Text('내 시험 문제나 강의 자료가 족보에 올라왔다면 알려 주세요. 요청을 받으면 바로 숨겨요.', style: textTheme.bodyMedium),
              AppTextField(label: '자료 찾기', hint: '과목이나 교수 이름 두 글자 이상', controller: _query, onChanged: _search),
              if (found != null)
                Text(found.isEmpty ? '맞는 자료를 찾지 못했어요.' : '자료 ${found.length}개', style: textTheme.bodyMedium),
            ],
          ),
        ),
        for (final exam in found ?? const <Exam>[]) ExamTile(exam: exam, onTap: () => setState(() => _picked = exam)),
      ],
    );
  }

  Widget _form(Exam picked) {
    final textTheme = Theme.of(context).textTheme;
    final ready = !_busy && [_name, _email, _reason].every((field) => field.text.trim().isNotEmpty);
    void changed(String _) => setState(() {});
    return Column(
      children: [
        Expanded(
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(AppSpace.s20),
            children: [
              Text(picked.courseName, style: textTheme.titleLarge),
              Text('${picked.instructor} 교수님 · ${picked.termName}', style: textTheme.bodyMedium),
              const SizedBox(height: AppSpace.s20),
              AppTextField(
                label: '이름',
                controller: _name,
                maxLength: 50,
                autofillHints: const [AutofillHints.name],
                textInputAction: TextInputAction.next,
                onChanged: changed,
              ),
              const SizedBox(height: AppSpace.s16),
              AppTextField(
                label: '이메일',
                controller: _email,
                maxLength: 100,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
                onChanged: changed,
              ),
              const SizedBox(height: AppSpace.s16),
              AppTextField(
                label: '어떤 권리가 있는 자료예요?',
                controller: _reason,
                keyboardType: TextInputType.multiline,
                minLines: 4,
                maxLines: 8,
                maxLength: 500,
                onChanged: changed,
              ),
              const SizedBox(height: AppSpace.s16),
              Text('이름과 이메일, 접속한 주소는 요청을 확인하고 답을 드리는 데만 써요.', style: textTheme.bodyMedium),
              Center(
                child: AppLinkButton(label: '다른 자료 고르기', onPressed: () => setState(() => _picked = null)),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpace.s20),
          child: AppButton(label: '삭제 요청하기', onPressed: ready ? () => _submit(picked) : null),
        ),
      ],
    );
  }
}
