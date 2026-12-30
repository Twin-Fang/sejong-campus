import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../auth/presentation/widgets/auth_layout.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/classroom.dart';
import '../classroom_labels.dart';
import '../widgets/permit_actions.dart';
import '../widgets/reservation_parts.dart';
import 'reservations_page.dart';

/// 예약 하나. 사용허가서에 적을 내용이거나, [justReserved]면 방금 신청한 뒤의 안내다.
class ReservationPage extends StatelessWidget {
  const ReservationPage({super.key, required this.number, this.justReserved = false});

  final String number;
  final bool justReserved;

  @override
  Widget build(BuildContext context) {
    return ReservationsScaffold(
      builder: (rows) {
        final found = rows.where((r) => r.number == number).firstOrNull;
        if (found == null) {
          return MessageView(
            message: '예약을 찾지 못했어요',
            actionLabel: '내 예약 보기',
            onAction: () => context.pushReplacement('/classrooms/reservations'),
          );
        }
        return justReserved ? _Done(found) : _Permit(found);
      },
    );
  }
}

class _Done extends StatelessWidget {
  const _Done(this.reservation);

  final Reservation reservation;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final Reservation(:confirmed, :slot, :building) = reservation;
    return AuthLayout(
      footer: [AppButton(label: '내 예약 보기', onPressed: () => context.pushReplacement('/classrooms/reservations'))],
      children: [
        Text(confirmed ? '예약이 확정됐어요' : '예약을 신청했어요', style: textTheme.headlineMedium),
        const SizedBox(height: AppSpace.s8),
        MutedText(confirmed ? '이제 사용허가서만 준비하면 돼요.' : '학교가 확인하면 확정돼요. 그동안 할 일이 있어요.'),
        const SizedBox(height: AppSpace.s20),
        Text(slotLabel(slot), style: textTheme.headlineSmall),
        Text('${roomLabel(building, reservation.room)} · ${slot.people}명', style: textTheme.bodyLarge),
        Align(
          alignment: Alignment.centerLeft,
          child: AppLinkButton(
            label: '지도에서 위치 보기',
            arrow: true,
            onPressed: () => context.push('${Uri(path: '/map', queryParameters: {'building': building})}'),
          ),
        ),
        const SizedBox(height: AppSpace.s20),
        VisitGuide(number: reservation.number),
      ],
    );
  }
}

/// 채운 사용허가서를 출력하거나, 종이와 같은 칸의 표를 보고 옮겨 적는다.
class _Permit extends StatelessWidget {
  const _Permit(this.reservation);

  final Reservation reservation;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final Reservation(:slot, :form) = reservation;
    const optional = '비워 둬도 돼요';
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s32),
      children: [
        Text(keepWords('사용허가서를 채워 뒀어요'), style: textTheme.headlineMedium),
        const SizedBox(height: AppSpace.s8),
        const MutedText('출력해서 수업과에 가져가 보세요. 수업과에서 받지 않으면 아래 내용을 옮겨 적어 주세요.'),
        const SizedBox(height: AppSpace.s20),
        PermitActions(reservation),
        const SizedBox(height: AppSpace.s32),
        Text(keepWords('이대로 옮겨 적어도 돼요'), style: textTheme.titleLarge),
        const SizedBox(height: AppSpace.s4),
        const MutedText('수업과에 있는 사용허가서와 칸 순서가 같아요.'),
        const SizedBox(height: AppSpace.s20),
        DecoratedBox(
          decoration: BoxDecoration(border: Border.all(color: context.colors.fgSubtle, width: .5)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
                child: Text(
                  '사용허가서',
                  textAlign: TextAlign.center,
                  style: textTheme.titleLarge?.copyWith(letterSpacing: 6),
                ),
              ),
              _PermitRow([('구분', '학생'), ('소속', reservation.department)]),
              _PermitRow([('성명', reservation.name), ('학번', reservation.studentId)]),
              _PermitRow([('연락처', form.phone), ('소속단체명', form.organization)]),
              _PermitRow([('내용', form.purpose)]),
              _PermitRow([('신청번호', reservation.number), ('참가인원', '${slot.people}명')]),
              _PermitRow([('신청장소', roomLabel(reservation.building, reservation.room))]),
              _PermitRow([('사용기간', '${permitTime(slot.date, slot.start)}\n~ ${permitTime(slot.date, slot.end)}')]),
              const _PermitRow([('요청사항', optional)], optional: true),
              const _PermitRow([('메모', optional)], optional: true),
              const _PermitRow([('날짜', '작성하는 날')]),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s16),
        const MutedText('학생회관 2층 수업과 · 강의실을 쓰기 전까지'),
        const SizedBox(height: AppSpace.s4),
        Text(
          keepWords('사용하는 날에는 작성한 사용허가서를 꼭 가져가 주세요.'),
          style: textTheme.bodyLarge?.copyWith(color: context.colors.fgBrand, fontWeight: AppFont.bold),
        ),
      ],
    );
  }
}

final _number = RegExp(r'^[\d-]+$');

/// 표의 한 줄. 큰 글자에서는 칸이 좁아 이름과 값 한 쌍씩 아래로 놓는다.
class _PermitRow extends StatelessWidget {
  const _PermitRow(this.cells, {this.optional = false});

  final List<(String, String)> cells;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    if (large && cells.length > 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final cell in cells) _row(context, [cell]),
        ],
      );
    }
    return _row(context, cells);
  }

  Widget _row(BuildContext context, List<(String, String)> cells) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final side = BorderSide(color: colors.fgSubtle, width: .5);
    Widget cell(String text, TextStyle? style) => Container(
      constraints: const BoxConstraints(minHeight: 44),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4, vertical: AppSpace.s8),
      decoration: BoxDecoration(border: Border.fromBorderSide(side)),
      child: _number.hasMatch(text)
          // 번호는 줄이 바뀌면 잘못 옮겨 적기 쉬워 한 줄에 맞춘다
          ? FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(text, style: style),
            )
          : Text(text, textAlign: TextAlign.center, style: style),
    );
    final valueStyle = textTheme.bodyMedium?.copyWith(
      color: optional ? colors.fgSubtle : colors.fgBrand,
      fontWeight: optional ? AppFont.regular : AppFont.bold,
    );
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (label, value) in cells) ...[
            SizedBox(
              width: MediaQuery.textScalerOf(context).scale(66),
              child: cell(label, textTheme.bodyMedium?.copyWith(fontSize: AppFont.s12)),
            ),
            Expanded(child: cell(value, valueStyle)),
          ],
        ],
      ),
    );
  }
}
