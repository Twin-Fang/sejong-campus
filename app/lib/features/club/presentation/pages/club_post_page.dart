import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../club_providers.dart';
import '../../domain/entities/club.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_form.dart';
import '../widgets/club_image_field.dart';
import '../widgets/managed_club_view.dart';

/// 모집 글과 소식 쓰기. [postId]가 new면 [type]의 새 글이고, 아니면 그 글을 고친다.
class ClubPostPage extends StatelessWidget {
  const ClubPostPage({super.key, required this.id, required this.postId, required this.type});

  final String id;
  final String postId;
  final ClubPostType type;

  @override
  Widget build(BuildContext context) {
    final isNew = postId == 'new';
    return ManagedClubView(
      id: id,
      title: isNew ? (type == ClubPostType.recruit ? '모집 글 쓰기' : '소식 쓰기') : '글 고치기',
      builder: (club) {
        if (isNew) return _PostForm(club: club, type: type);
        final post = club.posts.where((it) => it.id == postId).firstOrNull;
        return post == null
            ? const MessageView(scene: SolidScene.lost, message: '글을 찾지 못했어요. 이미 지웠을 수 있어요.')
            : _PostForm(club: club, type: post.type, initial: post);
      },
    );
  }
}

class _PostForm extends ConsumerStatefulWidget {
  const _PostForm({required this.club, required this.type, this.initial});

  final Club club;
  final ClubPostType type;
  final ClubPost? initial;

  @override
  ConsumerState<_PostForm> createState() => _PostFormState();
}

class _PostFormState extends ConsumerState<_PostForm> {
  late final _title = TextEditingController(text: widget.initial?.title);
  late final _content = TextEditingController(text: widget.initial?.content);
  late final _target = TextEditingController(text: widget.initial?.target);
  late final _applyMethod = TextEditingController(text: widget.initial?.applyMethod);
  late final _linkUrl = TextEditingController(text: widget.initial?.linkUrl);
  late final _image = ClubImageController(widget.initial?.image);
  late final _firstStartsOn = widget.initial?.startsOn ?? (_isRecruit ? seoulNow() : null);
  late DateTime? _startsOn = _firstStartsOn;
  late DateTime? _endsOn = widget.initial?.endsOn;
  late bool _always = _firstAlways;

  bool get _firstAlways => _isRecruit && widget.initial != null && widget.initial!.endsOn == null;

  bool get _isRecruit => widget.type == ClubPostType.recruit;

  @override
  void dispose() {
    for (final controller in <ChangeNotifier>[_title, _content, _target, _applyMethod, _linkUrl, _image]) {
      controller.dispose();
    }
    super.dispose();
  }

  bool _isChanged() {
    final initial = widget.initial;
    return _title.text != (initial?.title ?? '') ||
        _content.text != (initial?.content ?? '') ||
        _target.text != (initial?.target ?? '') ||
        _applyMethod.text != (initial?.applyMethod ?? '') ||
        _linkUrl.text != (initial?.linkUrl ?? '') ||
        _startsOn != _firstStartsOn ||
        _endsOn != initial?.endsOn ||
        _always != _firstAlways ||
        _image.picked != null ||
        _image.current?.id != initial?.image?.id;
  }

  Future<void> _send() async {
    final endsOn = _always ? null : _endsOn;
    if (_isRecruit && !_always && endsOn == null) {
      throw const AppException(reason: 'INVALID_REQUEST', message: '끝나는 날을 고르거나 언제든 지원할 수 있게 켜 주세요.');
    }
    final id = widget.club.basics.id, repository = ref.read(clubRepositoryProvider);
    final imageId = await _image.resolve((image) => repository.uploadPostImage(image.name, image.bytes));
    await repository.savePost(
      id,
      widget.initial?.id,
      ClubPostDraft(
        type: widget.type,
        title: _title.text.trim(),
        content: _content.text.trim(),
        startsOn: _startsOn,
        endsOn: endsOn,
        target: _target.text.trim(),
        applyMethod: _applyMethod.text.trim(),
        linkUrl: _linkUrl.text.trim(),
        imageId: imageId,
      ),
    );
    refreshClub(ref, id);
  }

  @override
  Widget build(BuildContext context) {
    return ClubForm(
      submitLabel: widget.initial != null ? '고친 글 저장하기' : (_isRecruit ? '모집 글 올리기' : '소식 올리기'),
      doneMessage: widget.initial == null ? '글을 올렸어요' : '글을 고쳤어요',
      onSubmit: _send,
      isChanged: _isChanged,
      children: [
        Text(
          keepWords('${widget.club.basics.name} 이름으로 올라가고 누구나 볼 수 있어요.'),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        AppTextField(label: '제목', controller: _title, maxLength: 60),
        _DayField(
          label: _isRecruit ? '시작하는 날' : '열리는 날 (없어도 돼요)',
          day: _startsOn,
          onChanged: (day) => setState(() => _startsOn = day),
          clearable: !_isRecruit,
        ),
        if (!_always)
          _DayField(
            label: _isRecruit ? '끝나는 날' : '끝나는 날 (없어도 돼요)',
            day: _endsOn,
            // 시작하는 날보다 앞은 고를 수 없다
            firstDay: _startsOn,
            onChanged: (day) => setState(() => _endsOn = day),
            clearable: !_isRecruit,
          ),
        if (_isRecruit) ...[
          AppSwitchRow(
            label: '언제든 지원할 수 있어요',
            description: '끄고 끝나는 날을 고르면 마감을 알려 드려요',
            padding: EdgeInsets.zero,
            value: _always,
            onChanged: (always) => setState(() => _always = always),
          ),
          AppTextField(label: '대상 (없어도 돼요)', hint: '세종대 재학생 누구나', controller: _target, maxLength: 100),
          AppTextField(
            label: '지원 방법',
            hint: '구글폼을 내면 문자로 알려 드려요',
            controller: _applyMethod,
            maxLength: 300,
            minLines: 2,
            maxLines: 5,
            keyboardType: TextInputType.multiline,
          ),
        ],
        AppTextField(
          label: _isRecruit ? '지원 링크' : '링크 (없어도 돼요)',
          hint: 'https://',
          controller: _linkUrl,
          maxLength: 500,
          keyboardType: TextInputType.url,
        ),
        AppTextField(
          label: _isRecruit ? '내용 (없어도 돼요)' : '내용',
          controller: _content,
          maxLength: 3000,
          minLines: 5,
          maxLines: 12,
          keyboardType: TextInputType.multiline,
        ),
        ClubImageField(label: '포스터', controller: _image),
      ],
    );
  }
}

/// 누르면 달력이 뜨는 날짜 칸.
class _DayField extends StatelessWidget {
  const _DayField({
    required this.label,
    required this.day,
    required this.onChanged,
    required this.clearable,
    this.firstDay,
  });

  final String label;
  final DateTime? day;
  final DateTime? firstDay;
  final ValueChanged<DateTime?> onChanged;

  /// 고른 날을 다시 비울 수 있는지.
  final bool clearable;

  Future<void> _pick(BuildContext context) async {
    final today = seoulNow(), first = firstDay ?? DateTime(today.year - 1), day = this.day ?? today;
    final picked = await showDatePicker(
      context: context,
      initialDate: day.isBefore(first) ? first : day,
      firstDate: first,
      lastDate: DateTime(today.year + 2, 12, 31),
      cancelText: '닫기',
      confirmText: '고르기',
    );
    if (picked != null && context.mounted) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final day = this.day;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s8,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold)),
        AppButton(label: day == null ? '날짜 고르기' : pastDateLabel(day), neutral: true, onPressed: () => _pick(context)),
        if (clearable && day != null)
          Align(
            alignment: Alignment.centerLeft,
            child: AppLinkButton(label: '날짜 빼기', onPressed: () => onChanged(null)),
          ),
      ],
    );
  }
}
