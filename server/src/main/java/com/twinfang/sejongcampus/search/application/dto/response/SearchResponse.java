package com.twinfang.sejongcampus.search.application.dto.response;

import com.fasterxml.jackson.annotation.JsonInclude;
import com.twinfang.sejongcampus.credit.core.CreditStatus;
import com.twinfang.sejongcampus.member.core.Interest;
import java.util.List;
import java.util.UUID;

// 응답 모양은 web/lib/api.ts의 SearchResponse와 같다. remainingToday는 무료 질문과 남은 크레딧으로 할 수 있는 질문 수다.
// 크레딧이 생기기 전에 저장한 질문 기록에는 credit이 없다.
// historyId는 방금 받은 답변을 신고할 때 쓴다. 저장한 기록과 답변 없이 목록만 준 응답에는 없다.
// alternative는 비교할 새 지침으로 만든 두 번째 답변이다. 비교할 때만 있고 저장한 기록에는 없다.
// freeQuestions는 오늘 남은 무료 질문 수다. 저장한 기록에는 없다.
// 이 필드들을 모르는 이전 서버로 되돌려도 저장한 기록을 읽을 수 있게 null이면 아예 쓰지 않는다
public record SearchResponse(Status status, ListReason listReason, List<Sentence> sentences, String nextAction,
    List<Source> sources, List<Step> steps, List<String> searched, int remainingToday,
    Integer credit, UUID historyId, @JsonInclude(JsonInclude.Include.NON_NULL) SearchResponse alternative,
    @JsonInclude(JsonInclude.Include.NON_NULL) Integer freeQuestions) {

  public SearchResponse withHistory(UUID historyId, SearchResponse alternative, int freeQuestions) {
    return new SearchResponse(status, listReason, sentences, nextAction, sources, steps, searched, remainingToday, credit, historyId,
        alternative, freeQuestions);
  }

  public enum Status { ANSWERED, NOT_FOUND, LIST_ONLY }

  // DAILY_LIMIT은 크레딧이 모자랄 때다. 이름은 이미 나간 앱이 읽어서 그대로 둔다. BUDGET은 하루 전체 답변 수를 넘었을 때다
  public enum ListReason { DAILY_LIMIT, BUDGET }

  public enum SourceStatus { CURRENT, EXPIRED }

  public record Sentence(String text, List<String> sources) {
  }

  // 교수면 documentId와 category가 null이고 description에 학과와 연구실 위치를 넣는다. 공지면 description이 null이다.
  // 우리 기능과 교내 식당이면 url이 /로 시작하는 우리 화면의 주소다
  public record Source(String sid, UUID documentId, String title, String url, SourceStatus status, Interest category,
      String description) {
  }

  public record Step(String label, int count) {
  }

  public static SearchResponse answered(List<Sentence> sentences, String nextAction, List<Source> sources, List<Step> steps,
      CreditStatus credit) {
    return new SearchResponse(Status.ANSWERED, null, sentences, nextAction, sources, steps, List.of(), credit.questions(),
        credit.balance(), null, null, null);
  }

  public static SearchResponse notFound(CreditStatus credit) {
    return new SearchResponse(Status.NOT_FOUND, null, List.of(), "", List.of(), List.of(), List.of("뜻으로 찾기"),
        credit.questions(), credit.balance(), null, null, null);
  }

  public static SearchResponse listOnly(ListReason reason, List<Source> sources, CreditStatus credit) {
    return new SearchResponse(Status.LIST_ONLY, reason, List.of(), "", sources, List.of(), List.of(),
        credit.questions(), credit.balance(), null, null, credit.freeQuestions());
  }
}
