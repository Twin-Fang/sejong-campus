import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../auth/presentation/widgets/step_bar.dart';
import '../../../club/domain/entities/club.dart' show ManagedClub;
import '../../../club/presentation/providers/club_data_providers.dart';
import '../../../club/presentation/widgets/club_fields.dart';
import '../../../club/presentation/widgets/club_form.dart';
import '../../../club/presentation/widgets/club_parts.dart';
import '../../../community/domain/entities/post.dart' show AuthorDisplay;
import '../../../community/presentation/community_labels.dart';
import '../../../feed/presentation/photo_tools.dart';
import '../../../market/presentation/widgets/form_fields.dart' show ChipField, WhenField;
import '../../../official/domain/entities/official.dart';
import '../../../official/official_providers.dart';
import '../../domain/entities/student_news.dart';
import '../../student_news_providers.dart';
import '../providers/student_news_data_providers.dart';
import '../student_news_labels.dart';
import '../widgets/news_poster.dart';

const _removePath = 'M6 6l12 12M18 6 6 18';
const _plusPath = 'M12 5v14M5 12h14';
final _link = RegExp(r'^https?://[A-Za-z0-9.-]+\.[A-Za-z]{2,}(:\d+)?([/?#]\S*)?$', caseSensitive: false);

/// 올려 둔 포스터. [path]는 받는 주소다.
typedef _Poster = ({String id, String path});

/// 처음에 채워 둘 것.
typedef _First = ({
  String? clubId,
  String? groupId,
  StudentNewsKind? kind,
  String title,
  List<_Poster> posters,
  DateTime? startsAt,
  DateTime? endsAt,
  String place,
  String description,
  String linkUrl,
});

const _First _empty = (
  clubId: null,
  groupId: null,
  kind: null,
  title: '',
  posters: [],
  startsAt: null,
  endsAt: null,
  place: '',
  description: '',
  linkUrl: '',
);

/// [clubs]와 [groups]는 이름을 고를 수 있는 동아리와 단체다.
typedef _Start = ({_First first, List<ManagedClub> clubs, List<OfficialAccount> groups, MyStudentNews? old});

typedef _Source = ({String? clubId, String? eventId, String? fromId, String? editId});

/// 폼을 열 때 필요한 것. 고치면 그 소식을, 동아리 행사에서 왔으면 이름과 때와 장소를, 끝난 소식을 새로 올리면 그 내용을 채운다.
final _startProvider = FutureProvider.autoDispose.family<_Start, _Source>((ref, source) async {
  final repository = ref.watch(studentNewsRepositoryProvider);
  if (source.editId case final id?) {
    final old = await repository.getMyOne(id);
    final posters = [for (final posterId in old.latest.posterIds) (id: posterId, path: posterPath(id, posterId))];
    return (
      first: _firstOf(old, old.latest, posters),
      clubs: const <ManagedClub>[],
      groups: const <OfficialAccount>[],
      old: old,
    );
  }
  final mine = await ref.read(myClubsProvider.future);
  final officials = await ref.read(officialRepositoryProvider).getMine();
  // 동아리의 계정은 동아리로 고른다. 멈춘 동아리나 단체의 이름으로는 올릴 수 없다
  final open = [
    for (final account in officials)
      if (account.open) account,
  ];
  final clubs = [
    for (final club in mine?.managed ?? const <ManagedClub>[])
      if (open.any((account) => account.id == club.clubId)) club,
  ];
  final groups = [
    for (final account in open)
      if (!account.isClub) account,
  ];
  if (source case (clubId: final clubId?, eventId: final eventId?, fromId: _, editId: _)) {
    final event = await ref.read(clubEventProvider((clubId: clubId, id: eventId)).future);
    // 부원에게 쓴 설명, 참가비, 신청서는 옮기지 않는다
    final first = (
      clubId: clubs.any((club) => club.clubId == clubId) ? clubId : null,
      groupId: null,
      kind: StudentNewsKind.gathering,
      title: event.name,
      posters: const <_Poster>[],
      startsAt: event.startsAt,
      endsAt: event.endsAt,
      place: event.place ?? '',
      description: '',
      linkUrl: '',
    );
    return (first: first, clubs: clubs, groups: groups, old: null);
  }
  final fromId = source.fromId;
  if (fromId == null) return (first: _empty, clubs: clubs, groups: groups, old: null);
  final from = await repository.getMyOne(fromId), content = from.news.content;
  // 포스터는 그 소식에 붙어 있어 새로 올린다. 때는 다시 고르게 비운다
  final posters = [
    for (final posterId in content.posterIds)
      await _upload(ref, await repository.getPoster(posterPath(fromId, posterId))),
  ];
  return (first: _firstOf(from, content, posters, isAgain: true), clubs: clubs, groups: groups, old: null);
});

_First _firstOf(MyStudentNews news, StudentNewsContent content, List<_Poster> posters, {bool isAgain = false}) => (
  clubId: news.news.host.club?.id,
  groupId: news.news.host.group?.id,
  kind: content.kind,
  title: content.title,
  posters: posters,
  startsAt: isAgain ? null : content.startsAt,
  endsAt: isAgain ? null : content.endsAt,
  place: content.place ?? '',
  description: content.description,
  linkUrl: content.linkUrl ?? '',
);

Future<_Poster> _upload(Ref ref, Uint8List bytes) async =>
    _uploaded(await ref.read(studentNewsRepositoryProvider).uploadPoster(bytes));

_Poster _uploaded(String id) => (id: id, path: '/api/files/$id/content');

/// 소식 올리기. [editId]를 주면 고쳐서 다시 신청한다.
class StudentNewsFormPage extends ConsumerWidget {
  const StudentNewsFormPage({super.key, this.clubId, this.eventId, this.fromId, this.editId});

  final String? clubId;
  final String? eventId;
  final String? fromId;
  final String? editId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = _startProvider((clubId: clubId, eventId: eventId, fromId: fromId, editId: editId));
    final async = ref.watch(provider);
    if (async.value case final start?) return _Form(start);
    return BackScaffold(
      title: editId == null ? '소식 올리기' : '소식 고치기',
      body: async.hasError && !async.isLoading
          ? MessageView.error(async.error!, title: '소식을 쓸 준비를 하지 못했어요', onRetry: () => ref.invalidate(provider))
          : const SkeletonForm(),
    );
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form(this.start);

  final _Start start;

  _First get first => start.first;
  MyStudentNews? get old => start.old;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

enum _Step { name, poster, time }

class _FormState extends ConsumerState<_Form> with KeepsDraft<_Form, Map<String, Object?>>, ClubDraft<_Form> {
  late String? _clubId = widget.first.clubId;
  late String? _groupId = widget.first.groupId;
  late StudentNewsKind? _kind = widget.first.kind;
  late List<_Poster> _posters = widget.first.posters;
  late DateTime? _startsAt = widget.first.startsAt;
  late DateTime? _endsAt = widget.first.endsAt;
  late final _title = TextEditingController(text: widget.first.title);
  late final _place = TextEditingController(text: widget.first.place);
  late final _description = TextEditingController(text: widget.first.description);
  late final _linkUrl = TextEditingController(text: widget.first.linkUrl);
  _Step _step = _Step.name;
  bool _uploading = false;

  Map<String, TextEditingController> get _fields => {
    'title': _title,
    'place': _place,
    'description': _description,
    'linkUrl': _linkUrl,
  };

  bool get _isLive => widget.old?.isLive ?? false;

  @override
  String get draftName =>
      'student-news ${widget.old?.news.id} ${widget.first.clubId} ${widget.first.groupId} ${widget.first.title}';

  @override
  Map<String, Object?> get draft => {
    for (final MapEntry(:key, :value) in _fields.entries) key: value.text,
    'clubId': _clubId,
    'groupId': _groupId,
    'kind': _kind?.name,
    'posters': [
      for (final poster in _posters) [poster.id, poster.path],
    ],
    'startsAt': _startsAt?.toIso8601String(),
    'endsAt': _endsAt?.toIso8601String(),
  };

  @override
  set draft(Map<String, Object?> kept) {
    for (final MapEntry(:key, :value) in _fields.entries) {
      value.text = kept[key]! as String;
    }
    _clubId = kept['clubId'] as String?;
    _groupId = kept['groupId'] as String?;
    _kind = StudentNewsKind.values.asNameMap()[kept['kind']];
    _posters = [
      for (final poster in kept['posters']! as List)
        (id: (poster as List).first as String, path: poster.last as String),
    ];
    _startsAt = DateTime.tryParse(kept['startsAt'] as String? ?? '');
    _endsAt = DateTime.tryParse(kept['endsAt'] as String? ?? '');
  }

  @override
  void dispose() {
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  void _go(_Step step) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _step = step);
  }

  Future<void> _pick() async {
    final repository = ref.read(studentNewsRepositoryProvider);
    setState(() => _uploading = true);
    final photos = await pickPhotoDrafts(context, max: maxPosters - _posters.length);
    for (final photo in photos) {
      if (!mounted) return;
      String? id;
      await attempt(context, () async => id = await repository.uploadPoster(await renderPhoto(photo, null)));
      if (!mounted) return;
      final done = id != null;
      if (id case final id?) setState(() => _posters = [..._posters, _uploaded(id)]);
      if (!done) break;
    }
    if (mounted) setState(() => _uploading = false);
  }

  Future<String?> _send() async {
    final container = ProviderScope.containerOf(context);
    String? textOf(TextEditingController field) => field.text.trim().isEmpty ? null : field.text.trim();
    final id = await ref.read(studentNewsRepositoryProvider).save(widget.old?.news.id, (
      clubId: _clubId,
      groupId: _groupId,
      content: StudentNewsContent(
        kind: _kind!,
        title: _title.text.trim(),
        startsAt: _startsAt!,
        endsAt: _endsAt!,
        place: textOf(_place),
        description: _description.text.trim(),
        linkUrl: textOf(_linkUrl),
        posterIds: [for (final poster in _posters) poster.id],
      ),
    ));
    refreshStudentNews(container);
    return '/student-news/sent/$id';
  }

  String? get _periodError {
    final startsAt = _startsAt, endsAt = _endsAt;
    if (startsAt == null || endsAt == null) return null;
    if (!endsAt.isAfter(startsAt)) return '끝나는 때를 시작하는 때보다 뒤로 골라 주세요.';
    return endsAt.isAfter(DateTime.now()) ? null : '끝나는 때를 지금보다 뒤로 골라 주세요.';
  }

  bool get _isLinkWrong => _linkUrl.text.trim().isNotEmpty && !_link.hasMatch(_linkUrl.text.trim());

  @override
  Widget build(BuildContext context) => ClubForm(
    key: ValueKey(_step),
    title: widget.old == null ? '소식 올리기' : '소식 고치기',
    submitLabel: switch (_step) {
      _Step.name => '포스터 올리기',
      _Step.poster => '때와 장소 적기',
      _Step.time => widget.old == null ? '올려 달라고 신청하기' : '다시 신청하기',
    },
    doneMessage: null,
    leaveTitle: '신청하지 않고 나갈까요?',
    isDirty: isDirty,
    isReady: switch (_step) {
      _Step.name => _kind != null,
      _Step.poster => _posters.isNotEmpty && !_uploading && _title.text.trim().isNotEmpty,
      _Step.time =>
        _startsAt != null &&
            _endsAt != null &&
            _periodError == null &&
            !_isLinkWrong &&
            _description.text.trim().isNotEmpty,
    },
    onBack: switch (_step) {
      _Step.name => null,
      _Step.poster => () => _go(_Step.name),
      _Step.time => () => _go(_Step.poster),
    },
    onNext: switch (_step) {
      _Step.name => () => _go(_Step.poster),
      _Step.poster => () => _go(_Step.time),
      _Step.time => null,
    },
    onSubmit: _send,
    children: [
      StepBar(step: _step.index + 1, total: _Step.values.length),
      ...switch (_step) {
        _Step.name => _nameFields(),
        _Step.poster => _posterFields(),
        _Step.time => _timeFields(),
      },
    ],
  );

  Widget _heading(String text, [String? note]) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpace.s4,
    children: [
      Semantics(header: true, child: Text(keepWords(text), style: Theme.of(context).textTheme.headlineMedium)),
      if (note != null) Text(keepWords(note), style: Theme.of(context).textTheme.bodyMedium),
    ],
  );

  void _pickName({String? clubId, String? groupId}) => setState(() {
    _clubId = clubId;
    _groupId = groupId;
  });

  /// 누구 이름으로 올릴지는 처음 신청할 때만 고른다.
  List<Widget> _nameFields() {
    final old = widget.old, me = ref.watch(meProvider).value;
    final why = old == null ? null : (old.isLive ? old.edit?.reason : old.reason);
    return [
      _heading(
        old == null ? '누구 이름으로 올릴까요?' : '어떤 소식이에요?',
        old == null ? null : '${hostName(old.news.host)} 이름으로 올려요.',
      ),
      if (why != null)
        Container(
          padding: const EdgeInsets.all(AppSpace.s16),
          decoration: BoxDecoration(
            color: context.colors.bgBrandWeak,
            borderRadius: BorderRadius.circular(AppRadius.r3),
          ),
          child: Text(keepWords(why), style: Theme.of(context).textTheme.bodyLarge),
        ),
      if (old == null)
        Column(
          children: [
            ClubChoice(
              label: me == null ? '내 이름' : AuthorDisplay.full.nameOf(me),
              about: '다른 학생에게 이렇게 보여요',
              selected: _clubId == null && _groupId == null,
              onTap: () => _pickName(),
            ),
            for (final club in widget.start.clubs)
              ClubChoice(
                label: club.name,
                about: '운영하는 동아리',
                selected: _clubId == club.clubId,
                onTap: () => _pickName(clubId: club.clubId),
              ),
            for (final group in widget.start.groups)
              ClubChoice(
                label: group.name,
                about: '맡은 단체 · 내 이름은 다른 학생에게 보이지 않아요',
                selected: _groupId == group.id,
                onTap: () => _pickName(groupId: group.id),
              ),
          ],
        ),
      ChipField(
        label: old == null ? '어떤 소식이에요?' : '종류',
        options: [for (final kind in StudentNewsKind.values) (kind, kind.label)],
        selected: _kind,
        onSelect: (kind) => setState(() => _kind = kind),
      ),
    ];
  }

  List<Widget> _posterFields() => [
    _heading('포스터를 올려 주세요', '5장까지 올릴 수 있고, 첫 장이 목록에 보여요.'),
    GridView.count(
      crossAxisCount: 3,
      crossAxisSpacing: AppSpace.s10,
      mainAxisSpacing: AppSpace.s10,
      childAspectRatio: posterRatio,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        for (final (index, poster) in _posters.indexed)
          _PosterTile(
            key: ValueKey(poster.id),
            path: poster.path,
            index: index,
            onRemove: _uploading
                ? null
                : () => setState(
                    () => _posters = [
                      for (final it in _posters)
                        if (it != poster) it,
                    ],
                  ),
          ),
        if (_posters.length < maxPosters)
          Material(
            color: context.colors.bgNeutralWeak,
            borderRadius: BorderRadius.circular(AppRadius.r3),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: _uploading ? null : _pick,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: AppSpace.s4,
                children: [
                  const LineIcon(_plusPath),
                  Text(
                    _uploading
                        ? '올리고 있어요'
                        : _posters.isEmpty
                        ? '포스터 고르기'
                        : '${_posters.length}/$maxPosters',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
    AppTextField(label: '제목', hint: '겨울밤 작은 음악회', controller: _title, maxLength: 60, onChanged: redraw),
  ];

  List<Widget> _timeFields() => [
    _heading('언제, 어디서 해요?'),
    WhenField(label: '시작하는 때', at: _startsAt, onChanged: (at) => setState(() => _startsAt = at)),
    WhenField(label: '끝나는 때', at: _endsAt, onChanged: (at) => setState(() => _endsAt = at)),
    if (_periodError case final error?) ClubFieldError(error),
    const ClubNote('끝나는 때가 지나면 목록에서 내려가요.'),
    AppTextField(label: '장소 (없어도 돼요)', hint: '학생회관 소극장', controller: _place, maxLength: 100, onChanged: redraw),
    ClubTextArea(
      label: '내용',
      hint: '누가 올 수 있는지, 무엇을 하는지 적어 주세요',
      controller: _description,
      maxLength: 1000,
      onChanged: redraw,
    ),
    AppTextField(
      label: '링크 (없어도 돼요)',
      hint: 'https://',
      controller: _linkUrl,
      maxLength: 500,
      keyboardType: TextInputType.url,
      onChanged: redraw,
    ),
    if (_isLinkWrong) const ClubFieldError('http://나 https://로 시작하는 주소를 적어 주세요.'),
    ClubNote('확인한 뒤에 올라가요. ${_isLive ? '그동안 고치기 전 소식이 보여요.' : '그동안 다른 학생에게는 보이지 않아요.'}'),
  ];
}

/// 올린 포스터 한 장과 빼는 버튼. 첫 장에는 표시를 붙인다.
class _PosterTile extends StatelessWidget {
  const _PosterTile({super.key, required this.path, required this.index, required this.onRemove});

  static const _shade = Color(0x9E000000);

  final String path;
  final int index;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      NewsPoster(path, label: '${index + 1}번째 포스터'),
      Align(
        alignment: Alignment.topRight,
        child: IconButton(
          tooltip: '${index + 1}번째 포스터 빼기',
          onPressed: onRemove,
          icon: const DecoratedBox(
            decoration: BoxDecoration(color: _shade, shape: BoxShape.circle),
            child: Padding(
              padding: EdgeInsets.all(AppSpace.s6),
              child: LineIcon(_removePath, size: 14, color: AppColors.onSolid),
            ),
          ),
        ),
      ),
      if (index == 0)
        Positioned(
          left: AppSpace.s6,
          bottom: AppSpace.s6,
          child: DecoratedBox(
            decoration: BoxDecoration(color: _shade, borderRadius: BorderRadius.circular(AppRadius.r1)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8, vertical: AppSpace.s2),
              child: Text('첫 장', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.onSolid)),
            ),
          ),
        ),
    ],
  );
}

/// 신청한 뒤의 화면.
class StudentNewsSentPage extends ConsumerWidget {
  const StudentNewsSentPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watch(myStudentNewsProvider(id)).value, textTheme = Theme.of(context).textTheme;
    void leave() => context.canPop() ? context.pop() : context.go('/');
    return BackScaffold(
      onBack: leave,
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpace.s20),
                child: Column(
                  spacing: AppSpace.s6,
                  children: [
                    SizedBox(
                      width: 150,
                      child: item == null
                          ? const AspectRatio(aspectRatio: posterRatio)
                          : NewsPoster(posterPath(id, item.latest.posterIds.first)),
                    ),
                    const SizedBox(height: AppSpace.s12),
                    Text('신청했어요', style: textTheme.headlineMedium),
                    Text(
                      keepWords(
                        '확인하고 나면 알려 드려요.\n${item?.isLive ?? false ? '그동안 고치기 전 소식이 보여요.' : '그동안 다른 학생에게는 보이지 않아요.'}',
                      ),
                      textAlign: TextAlign.center,
                      style: textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s20),
            child: Row(
              spacing: AppSpace.s8,
              children: [
                Expanded(
                  child: AppButton(label: '닫기', neutral: true, onPressed: leave),
                ),
                Expanded(
                  child: AppButton(label: '내가 올린 소식', onPressed: () => context.pushReplacement('/student-news/mine')),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
