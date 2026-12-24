import 'package:dio/dio.dart';

class SearchRemoteDataSource {
  const SearchRemoteDataSource(this._dio);

  // 서버는 워커 호출마다 120초까지 기다리고, 임베딩(60초)과 답(100초)이 이어질 수 있어 이 요청만 길게 받는다
  static const _answerTimeout = Duration(seconds: 180);

  final Dio _dio;

  Future<Map<String, dynamic>> ask(String question) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/search',
      data: {'question': question},
      options: Options(receiveTimeout: _answerTimeout),
    );
    return response.data!;
  }

  Future<List<dynamic>> getHistory() async {
    final response = await _dio.get<List<dynamic>>('/api/search/history');
    return response.data!;
  }

  Future<void> report(String historyId, String reason) =>
      _dio.post<void>('/api/search/history/${Uri.encodeComponent(historyId)}/report', data: {'reason': reason});

  Future<void> rate(String historyId, String rating, String? reason) => _dio.put<void>(
    '/api/search/history/${Uri.encodeComponent(historyId)}/feedback',
    data: {'rating': rating, 'reason': reason},
  );

  Future<void> cancelRating(String historyId) =>
      _dio.delete<void>('/api/search/history/${Uri.encodeComponent(historyId)}/feedback');

  Future<void> choose(String historyId, String chosen) =>
      _dio.put<void>('/api/search/history/${Uri.encodeComponent(historyId)}/choice', data: {'chosen': chosen});
}
