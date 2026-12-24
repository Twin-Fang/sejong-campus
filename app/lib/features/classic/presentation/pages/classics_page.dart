import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/back_scaffold.dart';
import '../../../classroom/presentation/providers/classroom_data_providers.dart';
import '../../../classroom/presentation/widgets/school_connect_view.dart';
import '../../domain/entities/classic.dart';
import '../providers/classic_data_providers.dart';
import '../widgets/book_picker.dart';
import '../widgets/classic_confirm.dart';
import '../widgets/classic_home.dart';
import '../widgets/exam_picker.dart';

enum _Step { home, book, exam, confirm }

/// 고전독서 인증 현황에서 책, 날짜와 시간, 확인까지 한 화면씩 넘어간다. 고른 것은 뒤로 가도 남는다.
class ClassicsPage extends ConsumerStatefulWidget {
  const ClassicsPage({super.key});

  @override
  ConsumerState<ClassicsPage> createState() => _ClassicsPageState();
}

class _ClassicsPageState extends ConsumerState<ClassicsPage> {
  final _query = TextEditingController();
  _Step _step = _Step.home;
  String? _area;
  ClassicBook? _book;
  ClassicExam? _exam;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _go(_Step step) {
    FocusScope.of(context).unfocus();
    setState(() => _step = step);
  }

  void _reload() {
    ref.invalidate(classicProgressProvider);
    ref.invalidate(classicBooksProvider);
    ref.invalidate(classicExamsProvider);
  }

  void _leave() {
    _reload();
    setState(() {
      _book = null;
      _exam = null;
      _step = _Step.home;
    });
  }

  @override
  Widget build(BuildContext context) {
    // 단계를 옮겨도 받은 값이 남게 여기에서 모두 지켜본다
    final progress = ref.watch(classicProgressProvider);
    final books = ref.watch(classicBooksProvider);
    final exams = ref.watch(classicExamsProvider);
    final disconnected = [progress, books, exams].any((it) => !it.isLoading && isSchoolDisconnected(it.error));
    final book = _book, exam = _exam;
    final Widget body;
    if (disconnected) {
      body = SchoolConnectView(onConnected: _reload);
    } else if (_step == _Step.book) {
      final areas = progress.value?.areas ?? const <ClassicArea>[];
      // 덜 채운 영역이 앞에 온다
      final sorted = [...areas.where((it) => it.left > 0), ...areas.where((it) => it.left == 0)];
      body = BookPicker(
        areas: sorted,
        books: books,
        area: _area ?? sorted.firstOrNull?.name,
        query: _query,
        picked: book,
        onArea: (name) => setState(() => _area = name),
        onPick: (picked) => setState(() => _book = picked),
        onNext: () => _go(_Step.exam),
      );
    } else if (_step == _Step.exam) {
      body = ExamPicker(
        exams: exams,
        picked: exam,
        onPick: (picked) => setState(() => _exam = picked),
        onNext: () => _go(_Step.confirm),
      );
    } else if (_step == _Step.confirm && book != null && exam != null) {
      body = ClassicConfirm(
        book: book,
        exam: exam,
        onLeave: _leave,
        onDisconnected: _reload,
        onFull: () {
          ref.invalidate(classicExamsProvider);
          setState(() {
            _exam = null;
            _step = _Step.exam;
          });
        },
      );
    } else {
      body = ClassicHome(progress: progress, exams: exams, onReload: _reload, onStart: () => _go(_Step.book));
    }
    return BackScaffold(
      title: '고전독서 인증',
      onBack: _step == _Step.home || disconnected ? null : () => _go(_Step.values[_step.index - 1]),
      body: body,
    );
  }
}
