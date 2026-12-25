import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../classroom/presentation/providers/classroom_data_providers.dart';
import '../../../classroom/presentation/widgets/school_connect_view.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../notice/presentation/widgets/loadable.dart';
import '../../../space/presentation/widgets/space_head.dart';
import '../../domain/entities/reading_room.dart';
import '../providers/reading_room_providers.dart';

const _side = EdgeInsets.symmetric(horizontal: AppSpace.s20);

String freeLabel(int free) => free > 0 ? '$free자리 비어 있어요' : '자리가 모두 찼어요';

/// 학술정보원 열람실의 빈자리와 내 좌석. 빈자리는 로그인하지 않아도 본다.
class ReadingRoomsPage extends ConsumerStatefulWidget {
  const ReadingRoomsPage({super.key});

  @override
  ConsumerState<ReadingRoomsPage> createState() => _ReadingRoomsPageState();
}

class _ReadingRoomsPageState extends ConsumerState<ReadingRoomsPage> {
  bool _connecting = false;

  Future<void> _refresh() async {
    if (ref.read(sessionTokenProvider) != null) ref.invalidate(mySeatProvider);
    ref.invalidate(readingRoomsProvider);
    // 실패는 화면(Loadable)이 알린다
    await ref.read(readingRoomsProvider.future).then<void>((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    if (_connecting) {
      void close() => setState(() => _connecting = false);
      return BackScaffold(
        title: '열람실',
        onBack: close,
        body: SchoolConnectView(
          onConnected: () {
            ref.invalidate(mySeatProvider);
            close();
          },
        ),
      );
    }
    final loggedIn = ref.watch(sessionTokenProvider) != null;
    return BackScaffold(
      title: spaceTitle,
      body: AppRefreshView(
        onRefresh: _refresh,
        slivers: [
          SliverList.list(
            children: [
              const SpaceTabs(readingRoomsPath),
              if (loggedIn) ...[
                Padding(
                  padding: const EdgeInsets.all(AppSpace.s20),
                  child: _MySeat(onConnect: () => setState(() => _connecting = true)),
                ),
                const SectionGap(),
              ],
              const SizedBox(height: AppSpace.s20),
              Loadable(
                value: ref.watch(readingRoomsProvider),
                onRetry: () => ref.invalidate(readingRoomsProvider),
                builder: (rooms) => _Rooms(rooms),
              ),
              const SizedBox(height: AppSpace.s32),
            ],
          ),
        ],
      ),
    );
  }
}

class _Rooms extends StatelessWidget {
  const _Rooms(this.rooms);

  final List<ReadingRoom> rooms;

  @override
  Widget build(BuildContext context) {
    final free = rooms.fold(0, (sum, room) => sum + room.free);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: _side,
          child: Text(keepWords('지금 앉을 수 있는 자리가 $free개 있어요'), style: Theme.of(context).textTheme.titleLarge),
        ),
        const SizedBox(height: AppSpace.s8),
        for (final room in rooms)
          AppRow(
            label: room.name,
            description: '전체 ${room.total}자리',
            value: freeLabel(room.free),
            onTap: () => context.push('/reading-rooms/${room.id}'),
          ),
      ],
    );
  }
}

class _MySeat extends ConsumerWidget {
  const _MySeat({required this.onConnect});

  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final mine = ref.watch(mySeatProvider);
    // 학교 접속이 끊겼어도 빈자리는 볼 수 있게 비밀번호는 누른 뒤에 받는다
    final disconnected = isSchoolDisconnected(mine.error) && !mine.isLoading;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s8,
      children: [
        Text('내 좌석', style: textTheme.titleLarge),
        if (disconnected) ...[
          const MutedText('학교 계정을 한 번 더 확인하면 내 좌석을 볼 수 있어요.'),
          AppButton(label: '내 좌석 보기', neutral: true, onPressed: onConnect),
        ] else
          Loadable(
            value: mine,
            onRetry: () => ref.invalidate(mySeatProvider),
            builder: (mySeat) => _seat(context, mySeat),
          ),
      ],
    );
  }

  Widget _seat(BuildContext context, MySeat mySeat) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s4,
      children: [
        if (mySeat.seat case final seat?) ...[
          Text('${seat.room} ${seat.number}번', style: textTheme.headlineMedium),
          Text([if (seat.time.isNotEmpty) seat.time, '연장 ${seat.extensions}번'].join(' · '), style: textTheme.bodyLarge),
          const MutedText('연장과 발권 확정은 도서관에서 학교 앱으로 할 수 있어요.'),
        ] else
          const MutedText('앉은 자리가 있으면 여기에 보여요.'),
        if (mySeat.penalty case final penalty?) MutedText('반납하지 않은 자리가 있어 이용이 제한됐어요: $penalty'),
      ],
    );
  }
}
