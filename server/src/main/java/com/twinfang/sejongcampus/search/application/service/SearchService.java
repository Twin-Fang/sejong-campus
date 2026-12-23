package com.twinfang.sejongcampus.search.application.service;

import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import com.twinfang.sejongcampus.search.application.dto.response.SearchResponse;
import com.twinfang.sejongcampus.search.application.dto.response.SearchResponse.Sentence;
import com.twinfang.sejongcampus.search.application.dto.response.SearchResponse.Source;
import com.twinfang.sejongcampus.search.application.dto.response.SearchResponse.SourceStatus;
import com.twinfang.sejongcampus.search.application.dto.response.SearchResponse.Step;
import com.twinfang.sejongcampus.search.infrastructure.client.WorkerClient;
import com.twinfang.sejongcampus.search.infrastructure.client.WorkerClient.Answer;
import com.twinfang.sejongcampus.search.infrastructure.repository.NoticeChunkRepository;
import com.twinfang.sejongcampus.search.infrastructure.repository.NoticeChunkRepository.MatchedChunk;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.UUID;
import java.util.stream.Collectors;
import java.util.stream.IntStream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

// 워커 응답을 기다리는 동안 DB 연결을 잡지 않도록 트랜잭션을 걸지 않는다
@Service
@RequiredArgsConstructor
public class SearchService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  private final NoticeChunkRepository noticeChunkRepository;
  private final WorkerClient workerClient;
  private final QuestionLimiter questionLimiter;
  private final SettingService settingService;

  public SearchResponse search(UUID memberId, String question) {
    LocalDate today = LocalDate.now(SEOUL);
    List<List<MatchedChunk>> notices = findNotices(question, today);
    List<Source> sources = IntStream.range(0, notices.size())
        .mapToObj(index -> toSource(index + 1, notices.get(index).getFirst(), today))
        .toList();
    if (questionLimiter.remaining(memberId) == 0) {
      return SearchResponse.dailyLimit(sources);
    }

    Answer answer = workerClient.chat(question, notices.stream().map(this::toDocument).toList());
    int remaining = questionLimiter.use(memberId);
    List<Sentence> sentences = answer.sentences().stream()
        .map(sentence -> new Sentence(sentence.text(), sentence.sources().stream()
            .filter(number -> number >= 1 && number <= sources.size())
            .map(number -> sources.get(number - 1).sid())
            .toList()))
        .toList();
    List<Source> cited = sources.stream()
        .filter(source -> sentences.stream().anyMatch(sentence -> sentence.sources().contains(source.sid())))
        .toList();
    // 출처를 댈 수 없는 답은 보여 주지 않는다
    if (!answer.found() || cited.isEmpty()) {
      return SearchResponse.notFound(remaining);
    }
    List<Step> steps = List.of(new Step("찾은 공지", sources.size()), new Step("답에 쓴 공지", cited.size()));
    return SearchResponse.answered(sentences, answer.nextAction(), cited, steps, remaining);
  }

  // 공지 하나에서 여러 조각이 걸리면 한 공지로 묶는다
  private List<List<MatchedChunk>> findNotices(String question, LocalDate today) {
    return new ArrayList<>(noticeChunkRepository.findNearest(
            workerClient.embed(question), today, settingService.getInt(SettingDefinition.SEARCH_CHUNK_LIMIT)).stream()
        .collect(Collectors.groupingBy(MatchedChunk::noticeId, LinkedHashMap::new, Collectors.toList()))
        .values());
  }

  private Source toSource(int number, MatchedChunk notice, LocalDate today) {
    boolean expired = notice.applyEnd() != null && notice.applyEnd().isBefore(today);
    return new Source("s" + number, notice.noticeId(), notice.title(), notice.url(),
        expired ? SourceStatus.EXPIRED : SourceStatus.CURRENT, notice.category());
  }

  private String toDocument(List<MatchedChunk> chunks) {
    MatchedChunk notice = chunks.getFirst();
    return """
        제목: %s
        부서: %s
        게시일: %s
        신청 기간: %s ~ %s

        %s""".formatted(notice.title(), notice.department(), notice.publishedAt(),
        notice.applyStart() == null ? "모름" : notice.applyStart(), notice.applyEnd() == null ? "모름" : notice.applyEnd(),
        chunks.stream().map(MatchedChunk::content).collect(Collectors.joining("\n...\n")));
  }
}
