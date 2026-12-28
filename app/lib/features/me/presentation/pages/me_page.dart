import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/widgets/edge_swipe_back.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../app_admin/presentation/providers/admin_providers.dart';
import '../../../app_admin/presentation/widgets/admin_entry.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../auth/domain/entities/profile.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../saves/presentation/providers/saves_provider.dart';
import '../providers/me_data_providers.dart';
import '../providers/me_open_provider.dart';
import '../widgets/academic_view.dart';
import '../widgets/account_view.dart';
import '../widgets/career_goal_editor.dart';
import '../widgets/community_view.dart';
import '../widgets/competency_view.dart';
import '../widgets/detail_layout.dart';
import '../widgets/eligible_now.dart';
import '../widgets/finance_view.dart';
import '../widgets/introduction_view.dart';
import '../widgets/me_view.dart';
import '../widgets/profile_editor.dart';
import '../widgets/profile_row.dart';
import '../widgets/summary_rows.dart';

/// 내 정보. 첫 화면은 "내 조건으로 지금 무엇을 할 수 있는지"에 답하고, 나머지는 한 줄씩 두고 누르면 연다.
class MePage extends ConsumerStatefulWidget {
  const MePage({super.key, this.edit});

  /// 주소의 ?edit= 값([ProfileField]의 이름). 다른 화면의 "평점 넣기" 같은 버튼으로 왔을 때 있다.
  final String? edit;

  @override
  ConsumerState<MePage> createState() => _MePageState();
}

class _MePageState extends ConsumerState<MePage> {
  /// 첫 화면의 아래 여백.
  double _bottom = 0;

  @override
  void initState() {
    super.initState();
    _openFromAddress();
  }

  @override
  void didUpdateWidget(MePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.edit != oldWidget.edit) _openFromAddress();
  }

  void _openFromAddress() {
    final edit = widget.edit;
    if (edit == null) return;
    // 그리는 도중에는 상태와 주소를 바꿀 수 없다. 같은 칸을 다시 가리켜도 열리게 주소에서 지운다
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(meOpenProvider.notifier).edit(ProfileField.values.asNameMap()[edit]);
      context.go('/me');
    });
  }

  void _close() => ref.read(meOpenProvider.notifier).close();

  // 탭은 계속 살아 있어 돌아올 때 다시 받는다. 받는 동안과 실패했을 때는 보던 값을 둔다
  void _refresh() {
    ref.invalidate(meProvider);
    ref.invalidate(eligibleProvider);
    ref.invalidate(academicProvider);
    ref.invalidate(competencyProvider);
    ref.invalidate(creditProvider);
    ref.invalidate(missionsProvider);
    ref.invalidate(savesProvider);
    ref.invalidate(adminPendingProvider);
  }

  @override
  Widget build(BuildContext context) {
    for (final ProviderListenable<AsyncValue<Object?>> provider in [
      meProvider,
      eligibleProvider,
      academicProvider,
      competencyProvider,
    ]) {
      ref.listen(provider, (_, next) {
        // 보던 값이 있으면 화면은 그대로 두고 알리기만 한다
        if (next.hasError && !next.isLoading && next.value != null) {
          showErrorNotice(context, errorMessageOf(next.error!));
        }
      });
    }
    final open = ref.watch(meOpenProvider);
    final async = ref.watch(meProvider);
    final me = currentOf(async);
    final Widget body;
    if (me != null) {
      body = _body(me, open);
    } else if (async.hasError && !async.isLoading) {
      body = SafeArea(child: MessageView.error(async.error!, onRetry: () => ref.invalidate(meProvider)));
    } else {
      body = const Padding(
        padding: EdgeInsets.all(AppSpace.s20),
        child: Column(
          spacing: AppSpace.s16,
          children: [Skeleton(height: 56), Skeleton(height: 112), Skeleton(height: 56)],
        ),
      );
    }
    return RefetchOnReturn(
      path: '/me',
      onReturn: _refresh,
      child: PopScope(
        canPop: open.view == null && open.editing == null,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) leaveMeOpen(context, ref);
        },
        child: EdgeSwipeBack(enabled: open.view != null || open.editing != null, child: body),
      ),
    );
  }

  // 돌아왔을 때 보던 자리가 그대로이게 첫 화면은 자세한 화면 뒤에 숨겨 둔다
  Widget _body(Me me, MeOpen open) {
    final detail = _detail(me, open);
    // 자세한 화면에는 하단 메뉴가 없다. 그때 여백을 줄이면 맨 아래를 보던 자리가 밀린다
    if (detail == null) _bottom = MediaQuery.paddingOf(context).bottom;
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(offstage: detail != null, child: _summary(me)),
        ?detail,
      ],
    );
  }

  Widget? _detail(Me me, MeOpen open) {
    final (:view, :editing) = open;
    // 아직 평점이 없으면 적게 하지 않고 성적을 받는 화면을 연다
    if (editing == ProfileField.gpa && me.profile[editing] == null) {
      return const AcademicView(key: ValueKey(MeView.grades), view: MeView.grades);
    }
    if (editing != null) {
      return ProfileEditor(
        key: ValueKey(editing),
        field: editing,
        initial: me.profile[editing],
        major: me.major,
        fromSchool: editing == ProfileField.gpa && me.gpaFromSchool,
        onClose: _close,
      );
    }
    return switch (view) {
      null => null,
      MeView.profile => IntroductionView(me: me),
      MeView.time || MeView.grades => AcademicView(key: ValueKey(view), view: view),
      MeView.finance => const FinanceView(),
      MeView.competency => const CompetencyView(),
      MeView.community => CommunityView(me: me),
      MeView.account => AccountView(me: me),
      MeView.careerGoal => CareerGoalEditor(initial: me.careerGoal, onClose: _close),
    };
  }

  Widget _summary(Me me) {
    return ListView(
      // 떠 있는 하단 메뉴가 마지막 줄을 가리지 않게 비운다
      padding: EdgeInsets.only(top: AppSpace.s16, bottom: AppSpace.s24 + _bottom),
      children: [
        ProfileRow(me: me, onOpen: () => ref.read(meOpenProvider.notifier).view(MeView.profile)),
        if (me.appAdmin) ...[
          const SizedBox(height: AppSpace.s12),
          const Divider(),
          const AdminEntry(),
        ] else
          const SizedBox(height: AppSpace.s12),
        const SectionGap(),
        const SizedBox(height: AppSpace.s16),
        EligibleNow(
          me: me,
          async: ref.watch(eligibleProvider),
          onEdit: (field) => ref.read(meOpenProvider.notifier).edit(field),
          onRetry: () => ref.invalidate(eligibleProvider),
        ),
        const SizedBox(height: AppSpace.s16),
        const SectionGap(),
        SummaryRows(
          saves: ref.watch(savesProvider),
          academic: ref.watch(academicProvider),
          competency: ref.watch(competencyProvider),
          credit: ref.watch(creditProvider),
          claimable: currentOf(ref.watch(missionsProvider))?.claimable ?? 0,
          onOpen: (view) => ref.read(meOpenProvider.notifier).view(view),
          onSaves: () => context.push('/saved'),
          onKnowledge: () => context.push('/knowledge'),
          onCredit: () => context.push('/credit'),
          onFriends: () => context.push('/friends'),
        ),
      ],
    );
  }
}
