package com.twinfang.sejongcampus.search.application.dto.response;

import com.twinfang.sejongcampus.member.core.Interest;
import java.util.List;
import java.util.UUID;

// 응답 모양은 web/lib/api.ts의 SearchResponse와 같다
public record SearchResponse(Status status, ListReason listReason, List<Sentence> sentences, String nextAction,
    List<Source> sources, List<Step> steps, List<String> searched, int remainingToday) {

  public enum Status { ANSWERED, NOT_FOUND, LIST_ONLY }

  public enum ListReason { DAILY_LIMIT }

  public enum SourceStatus { CURRENT, EXPIRED }

  public record Sentence(String text, List<String> sources) {
  }

  // 교수면 documentId와 category가 null이고 description에 학과와 연구실 위치를 넣는다. 공지면 description이 null이다
  public record Source(String sid, UUID documentId, String title, String url, SourceStatus status, Interest category,
      String description) {
  }

  public record Step(String label, int count) {
  }

  public static SearchResponse answered(List<Sentence> sentences, String nextAction, List<Source> sources, List<Step> steps,
      int remainingToday) {
    return new SearchResponse(Status.ANSWERED, null, sentences, nextAction, sources, steps, List.of(), remainingToday);
  }

  public static SearchResponse notFound(int remainingToday) {
    return new SearchResponse(Status.NOT_FOUND, null, List.of(), "", List.of(), List.of(), List.of("뜻으로 찾기"), remainingToday);
  }

  public static SearchResponse dailyLimit(List<Source> sources) {
    return new SearchResponse(Status.LIST_ONLY, ListReason.DAILY_LIMIT, List.of(), "", sources, List.of(), List.of(), 0);
  }
}
