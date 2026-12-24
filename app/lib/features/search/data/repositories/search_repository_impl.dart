import 'package:dio/dio.dart';

import '../../../../core/network/dio_exception_mapper.dart';
import '../../domain/entities/answer_feedback.dart';
import '../../domain/entities/answer_report_reason.dart';
import '../../domain/entities/past_question.dart';
import '../../domain/entities/search_answer.dart';
import '../../domain/repositories/search_repository.dart';
import '../datasources/search_remote_data_source.dart';
import '../models/search_answer_model.dart';

class SearchRepositoryImpl implements SearchRepository {
  const SearchRepositoryImpl(this._remote);

  final SearchRemoteDataSource _remote;

  @override
  Future<SearchAnswer> ask(String question) async {
    try {
      return searchAnswerFromJson(await _remote.ask(question));
    } on DioException catch (error, stackTrace) {
      Error.throwWithStackTrace(toAppException(error), stackTrace);
    }
  }

  @override
  Future<List<PastQuestion>> getHistory() async {
    try {
      final rows = await _remote.getHistory();
      return [for (final row in rows) pastQuestionFromJson(row as Map<String, dynamic>)];
    } on DioException catch (error, stackTrace) {
      Error.throwWithStackTrace(toAppException(error), stackTrace);
    }
  }

  @override
  Future<void> report(String historyId, AnswerReportReason reason) async {
    try {
      await _remote.report(historyId, reason.name.toUpperCase());
    } on DioException catch (error, stackTrace) {
      Error.throwWithStackTrace(toAppException(error), stackTrace);
    }
  }

  @override
  Future<void> rate(String historyId, AnswerFeedback feedback) async {
    try {
      final rating = feedback.rating;
      await (rating == null
          ? _remote.cancelRating(historyId)
          : _remote.rate(historyId, rating.name.toUpperCase(), feedback.reason?.name.toUpperCase()));
    } on DioException catch (error, stackTrace) {
      Error.throwWithStackTrace(toAppException(error), stackTrace);
    }
  }

  @override
  Future<void> choose(String historyId, AnswerVersion version) async {
    try {
      await _remote.choose(historyId, version.name.toUpperCase());
    } on DioException catch (error, stackTrace) {
      Error.throwWithStackTrace(toAppException(error), stackTrace);
    }
  }
}
