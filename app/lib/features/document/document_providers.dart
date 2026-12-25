import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/document_parser.dart';
import 'domain/entities/document_block.dart';

/// 앱에 담아 둔 약관, 방침, 안내. 값은 파일 이름(terms, privacy, account-deletion, support)이다.
final documentProvider = FutureProvider.autoDispose.family<List<DocumentBlock>, String>(
  (ref, name) async => parseDocument(await rootBundle.loadString('assets/documents/$name.html')),
);
