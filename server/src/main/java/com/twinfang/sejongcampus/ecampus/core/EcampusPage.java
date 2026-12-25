package com.twinfang.sejongcampus.ecampus.core;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;

/** 집현캠퍼스 화면에서 읽은 것 */
public final class EcampusPage {

  private EcampusPage() {
  }

  /** 비교과는 courseNumber가 null이고 sections가 비어 있다. 공동 분반은 sections가 여러 개다 */
  public record Course(long id, String name, String courseNumber, List<String> sections, boolean extracurricular) {
  }

  /** 과목 화면. materials는 게시판이 아니라 과목 화면에 바로 올린 자료다 */
  public record CourseHome(List<Board> boards, List<Post> materials, List<Task> videos, boolean hasAssignments) {
  }

  public record Board(long id, PostKind kind) {
  }

  /** module은 집현캠퍼스 주소에 쓰는 이름이다(ubboard, ubfile, folder). pinned는 번호 없이 맨 위에 붙은 글이다 */
  public record Post(long sourceId, String module, String title, LocalDate postedOn, boolean pinned) {
  }

  /** done은 낸 과제이거나 다 본 영상인지. 집현캠퍼스가 알려 주지 않으면 null이다 */
  public record Task(long moduleId, TaskKind kind, String title, Instant startsAt, Instant endsAt, Boolean done) {
  }

  /** content는 태그를 뺀 글자다 */
  public record Article(Instant postedAt, String content, List<String> attachments, boolean hasImages) {
  }
}
