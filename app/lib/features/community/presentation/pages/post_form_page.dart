import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/leave_guard.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../notice/presentation/widgets/loadable.dart';
import '../../community_providers.dart';
import '../../domain/entities/attachment.dart';
import '../../domain/entities/post.dart';
import '../community_labels.dart';
import '../providers/community_data_providers.dart';
import '../widgets/attachment_field.dart';
import '../widgets/community_gate.dart';
import '../widgets/display_picker.dart';
import '../widgets/pending_view.dart';

// 서버 PostCreateRequest의 @Size와 맞춘다
const _maxTitle = 100;
const _maxContent = 10000;

// 관리자가 공간을 정하지 않은 게시판도 글을 쓰고 고칠 수 있어야 한다
const _noSpace = 'NONE';
const _groups = [...spaces, (_noSpace, '그 밖')];

const _downPath = 'M6 9l6 6 6-6';

String _titleOf({required bool edits}) => edits ? '글 고치기' : '글쓰기';

/// 글쓰기와 고치기. [postId]를 주면 고친다. [space]와 [boardId]는 목록에서 보던 공간과 게시판이다.
class PostFormPage extends ConsumerWidget {
  const PostFormPage({super.key, this.postId, this.space, this.boardId});

  final String? postId;
  final String? space;
  final String? boardId;

  Widget _frame(Widget body) => BackScaffold(
    title: _titleOf(edits: postId != null),
    body: body,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) => CommunityGate(
    frame: _frame,
    builder: (me) => switch (postId) {
      null => _Form(me: me, space: space, boardId: boardId),
      final id => _edit(ref, me, id),
    },
  );

  Widget _edit(WidgetRef ref, Me me, String id) {
    final provider = postThreadProvider(id);
    final async = ref.watch(provider);
    final post = async.value?.post;
    if (post == null) {
      return _frame(PendingView(async: async, failed: '글을 불러오지 못했어요', onRetry: () => ref.invalidate(provider)));
    }
    return post.mine ? _Form(me: me, post: post) : _frame(const MessageView(message: '내가 쓴 글만 고칠 수 있어요'));
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form({required this.me, this.post, this.space, this.boardId});

  final Me me;
  final Post? post;
  final String? space;
  final String? boardId;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

typedef _Draft = ({String title, String content, String? boardId, AuthorDisplay display, List<Attachment> files});

class _FormState extends ConsumerState<_Form> with KeepsDraft<_Form, _Draft> {
  late final _title = TextEditingController(text: widget.post?.title);
  late final _content = TextEditingController(text: widget.post?.content);
  late String? _boardId = widget.post?.boardId ?? widget.boardId;
  AuthorDisplay _display = AuthorDisplay.partial;
  late List<Attachment> _files = widget.post?.files ?? const [];
  bool _uploading = false;
  bool _busy = false;

  bool get _ready => !_busy && !_uploading && _title.text.trim().isNotEmpty && _content.text.trim().isNotEmpty;

  @override
  String get draftName => '글 ${widget.post?.id}';

  @override
  _Draft get draft => (title: _title.text, content: _content.text, boardId: _boardId, display: _display, files: _files);

  @override
  set draft(_Draft kept) {
    _title.text = kept.title;
    _content.text = kept.content;
    _boardId = kept.boardId;
    _display = kept.display;
    _files = kept.files;
  }

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    super.dispose();
  }

  // 새 글에서 게시판만 고른 것은 적은 것으로 보지 않는다
  bool _isChanged() {
    final post = widget.post;
    return _title.text != (post?.title ?? '') ||
        _content.text != (post?.content ?? '') ||
        !listEquals([for (final file in _files) file.id], [for (final file in post?.files ?? const []) file.id]) ||
        (post != null && _boardId != post.boardId);
  }

  // iOS의 여러 줄 칸에는 자판을 닫는 키가 없어 칸 밖을 누르면 닫는다
  void _hideKeyboard(PointerDownEvent _) => FocusManager.instance.primaryFocus?.unfocus();

  Future<void> _send() async {
    setState(() => _busy = true);
    final repository = ref.read(communityRepositoryProvider);
    final draft = (
      boardId: _boardId!,
      title: _title.text,
      content: _content.text,
      fileIds: [for (final file in _files) file.id],
    );
    var id = widget.post?.id;
    final sent = await attempt(context, () async {
      if (id case final post?) {
        await repository.updatePost(post, draft);
      } else {
        id = await repository.createPost(draft, _display);
      }
    });
    if (!mounted) return;
    if (!sent) return setState(() => _busy = false);
    if (widget.post != null) ref.invalidate(postThreadProvider(id!));
    AppHaptics.success();
    // 고친 뒤에는 아래에 깔린 글로 돌아가고, 새 글은 이 화면 자리에 연다
    if (widget.post != null && context.canPop()) {
      context.pop();
    } else {
      context.pushReplacement('/community/$id');
    }
  }

  Future<void> _pickBoard(List<(String, List<Board>)> groups) async {
    final picked = await showAppBottomSheet<String>(context, builder: (_) => _BoardSheet(groups, selected: _boardId));
    if (picked != null && mounted) setState(() => _boardId = picked);
  }

  Future<void> _pickDisplay() async {
    final picked = await pickDisplay(context, me: widget.me, selected: _display);
    if (picked != null && mounted) setState(() => _display = picked);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final boards = ref.watch(boardsProvider);
    // 해가 바뀌어 새로 쓸 수 없어도, 전에 쓴 글은 그 게시판에서 고친다
    final choices = [
      ...?boards.value?.where((board) => !hasOwnForm(board.id) && (board.writable || board.id == widget.post?.boardId)),
    ];
    final board = choices.where((board) => board.id == _boardId).firstOrNull;
    final contentStyle = textTheme.bodyLarge?.copyWith(fontSize: AppFont.s16, height: 1.6, fontWeight: AppFont.regular);
    return BackScaffold(
      title: _titleOf(edits: widget.post != null),
      actions: [
        _SubmitButton(busy: _busy, onPressed: _ready && board != null ? _send : null),
        const SizedBox(width: AppSpace.s16),
      ],
      body: LeaveGuard(
        isChanged: _isChanged,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s4, AppSpace.s20, AppSpace.s20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Loadable(
                      value: boards,
                      onRetry: () => ref.invalidate(boardsProvider),
                      errorText: '게시판을 불러오지 못했어요',
                      loading: const SizedBox(height: 44),
                      builder: (_) => Align(
                        alignment: Alignment.centerLeft,
                        child: _PickButton(
                          label: board == null ? '어디에 올릴까요?' : _nameOf(board),
                          color: colors.fgBrand,
                          onPressed: () => _pickBoard(_groupsOf(choices, first: widget.space)),
                        ),
                      ),
                    ),
                    TextField(
                      controller: _title,
                      maxLength: _maxTitle,
                      textInputAction: TextInputAction.next,
                      onChanged: (_) => setState(() {}),
                      onTapOutside: _hideKeyboard,
                      style: textTheme.headlineMedium?.copyWith(fontSize: AppFont.s22),
                      decoration: InputDecoration(
                        hintText: '제목을 적어 보세요',
                        hintStyle: textTheme.headlineMedium?.copyWith(fontSize: AppFont.s22, color: colors.fgSubtle),
                        counterText: '',
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
                      ),
                    ),
                    TextField(
                      controller: _content,
                      maxLength: _maxContent,
                      minLines: 6,
                      maxLines: null,
                      onChanged: (_) => setState(() {}),
                      onTapOutside: _hideKeyboard,
                      style: contentStyle,
                      decoration: InputDecoration(
                        hintText: board == null || board.description.isEmpty ? '내용을 적어 보세요' : board.description,
                        hintStyle: contentStyle?.copyWith(color: colors.fgSubtle),
                        hintMaxLines: 3,
                        counterText: '',
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
                      ),
                    ),
                    AttachmentList(
                      files: _files,
                      onChanged: (files) => setState(() => _files = files),
                      busy: _uploading,
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: AppSpace.s8),
              child: Row(
                children: [
                  Expanded(
                    child: AttachButtons(
                      files: _files,
                      onChanged: (files) => setState(() => _files = files),
                      busy: _uploading,
                      onBusy: (busy) => setState(() => _uploading = busy),
                    ),
                  ),
                  if (widget.post == null)
                    _PickButton(
                      label: _display.label,
                      semanticsLabel: '이름 표시 ${_display.label}',
                      color: colors.fgNeutral,
                      filled: true,
                      onPressed: _pickDisplay,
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

String _groupOf(Board board) => board.space ?? _noSpace;

/// "대학 · 자유". 공간을 정하지 않은 게시판은 이름만 적는다.
String _nameOf(Board board) => [
  for (final (value, label) in spaces)
    if (value == board.space) label,
  board.topic,
].join(' · ');

/// 공간마다 묶은 게시판. 보던 공간([first])을 맨 위에 둔다.
List<(String, List<Board>)> _groupsOf(List<Board> boards, {String? first}) => [
  for (final (value, label) in [
    ..._groups.where((group) => group.$1 == first),
    ..._groups.where((group) => group.$1 != first),
  ])
    if (boards.any((board) => _groupOf(board) == value))
      (label, [...boards.where((board) => _groupOf(board) == value)]),
];

/// 글 올릴 게시판을 고르는 창. 고른 게시판의 id를 돌려준다.
class _BoardSheet extends StatelessWidget {
  const _BoardSheet(this.groups, {required this.selected});

  final List<(String, List<Board>)> groups;
  final String? selected;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('어디에 올릴까요?', style: textTheme.headlineSmall),
          for (final (label, boards) in groups) ...[
            const SizedBox(height: AppSpace.s16),
            Text(label, style: textTheme.bodyMedium),
            const SizedBox(height: AppSpace.s8),
            Wrap(
              spacing: AppSpace.s8,
              runSpacing: AppSpace.s8,
              children: [
                for (final board in boards)
                  AppChip(
                    label: board.topic,
                    selected: board.id == selected,
                    onTap: () => Navigator.pop(context, board.id),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// 누르면 고르는 창이 올라오는 버튼. 지금 고른 것을 보여 준다.
class _PickButton extends StatelessWidget {
  const _PickButton({
    required this.label,
    required this.color,
    required this.onPressed,
    this.semanticsLabel,
    this.filled = false,
  });

  final String label;
  final String? semanticsLabel;
  final Color color;
  final bool filled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      foregroundColor: color,
      backgroundColor: filled ? context.colors.bgNeutralWeak : null,
      minimumSize: const Size(0, 44),
      padding: filled ? const EdgeInsets.symmetric(horizontal: AppSpace.s12) : EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r3)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpace.s4,
      children: [
        Flexible(
          child: Text(
            label,
            semanticsLabel: semanticsLabel,
            style: const TextStyle(fontSize: AppFont.s15, fontWeight: AppFont.bold),
          ),
        ),
        LineIcon(_downPath, size: 16, color: color),
      ],
    ),
  );
}

/// 머리줄 오른쪽의 올리기.
class _SubmitButton extends StatelessWidget {
  const _SubmitButton({required this.busy, required this.onPressed});

  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      minimumSize: const Size(0, 40),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
      backgroundColor: context.colors.fgBrand,
      foregroundColor: AppColors.onSolid,
      disabledBackgroundColor: context.colors.bgNeutralWeak,
      disabledForegroundColor: context.colors.fgSubtle,
      shape: const StadiumBorder(),
      textStyle: Theme.of(context).textTheme.labelLarge,
    ),
    child: Text(busy ? '올리고 있어요' : '올리기'),
  );
}
