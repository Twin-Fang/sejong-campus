import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../auth/presentation/widgets/auth_layout.dart';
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

/// 글쓰기와 고치기. [postId]를 주면 고친다. [boardId]는 목록에서 보던 게시판이다.
class PostFormPage extends ConsumerWidget {
  const PostFormPage({super.key, this.postId, this.boardId});

  final String? postId;
  final String? boardId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BackScaffold(
      title: postId == null ? '글쓰기' : '글 고치기',
      body: CommunityGate(
        builder: (me) => switch (postId) {
          null => _Form(me: me, boardId: boardId),
          final id => _edit(ref, me, id),
        },
      ),
    );
  }

  Widget _edit(WidgetRef ref, Me me, String id) {
    final provider = postThreadProvider(id);
    final async = ref.watch(provider);
    final post = async.value?.post;
    if (post == null) {
      return PendingView(async: async, failed: '글을 불러오지 못했어요', onRetry: () => ref.invalidate(provider));
    }
    return post.mine ? _Form(me: me, post: post) : const MessageView(message: '내가 쓴 글만 고칠 수 있어요');
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form({required this.me, this.post, this.boardId});

  final Me me;
  final Post? post;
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

  bool get _ready =>
      !_busy && !_uploading && _boardId != null && _title.text.trim().isNotEmpty && _content.text.trim().isNotEmpty;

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

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final boards = ref.watch(boardsProvider);
    final board = boards.value?.where((board) => board.id == _boardId).firstOrNull;
    final contentStyle = textTheme.bodyLarge?.copyWith(fontSize: AppFont.s16, height: 1.6, fontWeight: AppFont.regular);
    return AuthLayout(
      footer: [
        AppButton(
          label: _busy ? '올리고 있어요' : (widget.post == null ? '올리기' : '고친 글 올리기'),
          onPressed: _ready ? _send : null,
        ),
      ],
      children: [
        Loadable(
          value: boards,
          onRetry: () => ref.invalidate(boardsProvider),
          loading: const SizedBox(height: 44),
          builder: (boards) => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(
              spacing: AppSpace.s8,
              children: [
                for (final board in (boards ?? const <Board>[]).where(
                  // 해가 바뀌어 새로 쓸 수 없어도, 전에 쓴 글은 그 게시판에서 고친다
                  (board) => !hasOwnForm(board.id) && (board.writable || board.id == widget.post?.boardId),
                ))
                  AppChip(
                    label: board.name,
                    selected: board.id == _boardId,
                    onTap: () => setState(() => _boardId = board.id),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s8),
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
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: colors.strokeWeak)),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: colors.fgNeutral)),
          ),
        ),
        TextField(
          controller: _content,
          maxLength: _maxContent,
          minLines: 8,
          maxLines: null,
          onChanged: (_) => setState(() {}),
          onTapOutside: _hideKeyboard,
          style: contentStyle,
          decoration: InputDecoration(
            hintText: board == null ? '게시판을 고르고 내용을 적어 보세요' : board.description,
            hintStyle: contentStyle?.copyWith(color: colors.fgSubtle),
            hintMaxLines: 3,
            counterText: '',
            border: InputBorder.none,
          ),
        ),
        const Divider(),
        const SizedBox(height: AppSpace.s16),
        AttachmentField(
          files: _files,
          onChanged: (files) => setState(() => _files = files),
          onBusy: (busy) => setState(() => _uploading = busy),
        ),
        const SizedBox(height: AppSpace.s20),
        if (widget.post == null) ...[
          const Divider(),
          const SizedBox(height: AppSpace.s20),
          DisplayPicker(me: widget.me, selected: _display, onSelect: (display) => setState(() => _display = display)),
        ],
      ],
    );
  }
}
