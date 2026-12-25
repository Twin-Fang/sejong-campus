package com.twinfang.sejongcampus.ecampus.infrastructure.client;

import com.twinfang.sejongcampus.ecampus.core.EcampusPage.Article;
import com.twinfang.sejongcampus.ecampus.core.EcampusPage.Board;
import com.twinfang.sejongcampus.ecampus.core.EcampusPage.Course;
import com.twinfang.sejongcampus.ecampus.core.EcampusPage.CourseHome;
import com.twinfang.sejongcampus.ecampus.core.EcampusPage.Post;
import com.twinfang.sejongcampus.ecampus.core.EcampusPage.Task;
import com.twinfang.sejongcampus.ecampus.core.PostKind;
import com.twinfang.sejongcampus.ecampus.core.TaskKind;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;
import java.util.regex.MatchResult;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.stream.Stream;
import org.springframework.web.util.HtmlUtils;

/** 집현캠퍼스(Moodle) 화면을 읽는다. 과목에 따라 화면이 한국어이거나 영어라 되도록 글자 대신 주소와 class로 찾는다 */
final class EcampusParser {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final DateTimeFormatter SECOND = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");
  private static final DateTimeFormatter MINUTE = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm");

  private static final Pattern COURSE = Pattern.compile(
      "<li class=\"course-label[^>]*>.*?/course/view\\.php\\?id=(\\d+)\"(.*?)<h3>(.*?)</h3>", Pattern.DOTALL);
  private static final Pattern SEMESTER = Pattern.compile("<span class=\"semester-name\">.*?</span>", Pattern.DOTALL);
  // (011495-003), 공동 분반은 (000304(003)-000304(004)). 비교과의 (CSSL-03)은 과목번호가 아니다
  private static final Pattern COURSE_CODE = Pattern.compile("\\s*\\(((?:\\d{6}(?:-\\d{3}|\\(\\d{3}\\))-?)+)\\)\\s*$");
  private static final Pattern EXTRA_CODE = Pattern.compile("\\s*\\([A-Z]+-\\d+\\)\\s*$");
  private static final Pattern SECTION = Pattern.compile("(\\d{6})[-(](\\d{3})");

  private static final Pattern ACTIVITY = Pattern.compile("<li class=\"activity [^\"]*modtype_(\\w+)[^\"]*\" id=\"module-(\\d+)\"");
  private static final Pattern ACTIVITY_NAME = Pattern.compile("class=\"instancename\">(.*?)(?:<span class=\"accesshide|</span>)", Pattern.DOTALL);
  private static final Pattern PERIOD = Pattern.compile(
      "(\\d{4}-\\d{2}-\\d{2} \\d{2}:\\d{2}:\\d{2})\\s*~\\s*(\\d{4}-\\d{2}-\\d{2} \\d{2}:\\d{2}:\\d{2})");
  private static final Pattern COMPLETION = Pattern.compile("/i/completion-(?:auto|manual)-(y|pass|n|fail)");
  private static final Pattern NOTICE_BOARD = Pattern.compile("공지|announce|notice", Pattern.CASE_INSENSITIVE);
  private static final Pattern QUESTION_BOARD = Pattern.compile("질의|문의|q\\s*&\\s*a", Pattern.CASE_INSENSITIVE);
  private static final Pattern MATERIAL_BOARD = Pattern.compile("자료|양식|파일|file|material", Pattern.CASE_INSENSITIVE);

  private static final Pattern ROW = Pattern.compile("<tr[^>]*>(.*?)</tr>", Pattern.DOTALL);
  private static final Pattern CELL = Pattern.compile("<td[^>]*>(.*?)</td>", Pattern.DOTALL);
  private static final Pattern ARTICLE_LINK = Pattern.compile("<a [^>]*article\\.php\\?[^\"]*bwid=(\\d+)[^>]*>(.*?)</a>", Pattern.DOTALL);
  private static final Pattern SECRET = Pattern.compile("비밀글|/icon/(?:secret|lock)");
  private static final Pattern DATE = Pattern.compile("\\d{4}-\\d{2}-\\d{2}");
  private static final Pattern DATE_TIME = Pattern.compile("\\d{4}-\\d{2}-\\d{2} \\d{2}:\\d{2}");
  private static final Pattern ASSIGNMENT_LINK = Pattern.compile("<a [^>]*/mod/assign/view\\.php\\?id=(\\d+)[^>]*>(.*?)</a>", Pattern.DOTALL);
  private static final Pattern SUBMITTED = Pattern.compile("^(?:제출 완료|Submitted for grading)");
  private static final Pattern NOT_SUBMITTED = Pattern.compile("미제출|초안|재제출|No submission|Draft|Reopened", Pattern.CASE_INSENSITIVE);

  private static final Pattern ATTACHMENTS = Pattern.compile("<ul class=\"files\">(.*?)</ul>", Pattern.DOTALL);
  private static final Pattern LINK = Pattern.compile("<a\\b[^>]*?href=\"([^\"]*)\"[^>]*>(.*?)</a>", Pattern.DOTALL | Pattern.CASE_INSENSITIVE);
  private static final Pattern DIV = Pattern.compile("<(/?)div\\b[^>]*>", Pattern.CASE_INSENSITIVE);

  private EcampusParser() {
  }

  /** 읽지 못한 화면. 메시지에 화면의 내용을 넣지 않는다 */
  static class UnreadableException extends RuntimeException {

    UnreadableException(String part) {
      super(part);
    }
  }

  static List<Course> readCourses(String page) {
    // 과목이 하나도 없어도 이 틀은 있다. 틀이 없으면 다른 화면이므로 과목이 사라졌다고 보지 않는다
    if (!page.contains("front-box-course")) {
      throw new UnreadableException("내 과목");
    }
    List<Course> courses = COURSE.matcher(page).results().map(EcampusParser::toCourse).toList();
    if (courses.isEmpty() && page.contains("class=\"course-link\"")) {
      throw new UnreadableException("내 과목");
    }
    return courses;
  }

  private static Course toCourse(MatchResult found) {
    String title = text(SEMESTER.matcher(found.group(3)).replaceAll(""));
    Matcher code = COURSE_CODE.matcher(title);
    boolean extracurricular = found.group(2).contains("비교과");
    if (!code.find()) {
      return new Course(Long.parseLong(found.group(1)), EXTRA_CODE.matcher(title).replaceAll(""), null, List.of(), extracurricular);
    }
    List<MatchResult> sections = SECTION.matcher(code.group(1)).results().toList();
    return new Course(Long.parseLong(found.group(1)), title.substring(0, code.start()), sections.getFirst().group(1),
        sections.stream().map(it -> it.group(2)).distinct().toList(), extracurricular);
  }

  static CourseHome readCourseHome(String page) {
    if (!page.contains("id=\"page-course-view-")) {
      throw new UnreadableException("과목 화면");
    }
    List<MatchResult> starts = ACTIVITY.matcher(page).results().toList();
    List<Board> boards = new ArrayList<>();
    List<Post> materials = new ArrayList<>();
    List<Task> videos = new ArrayList<>();
    boolean hasAssignments = false;
    for (int i = 0; i < starts.size(); i++) {
      String module = starts.get(i).group(1);
      long id = Long.parseLong(starts.get(i).group(2));
      String item = page.substring(starts.get(i).start(), i + 1 < starts.size() ? starts.get(i + 1).start() : page.length());
      Matcher name = ACTIVITY_NAME.matcher(item);
      String title = name.find() ? text(name.group(1)) : "";
      switch (module) {
        case "ubboard" -> {
          PostKind kind = toBoardKind(item, title);
          if (kind != null) {
            boards.add(new Board(id, kind));
          }
        }
        case "ubfile", "folder" -> materials.add(new Post(id, module, requireTitle(title), null, false));
        case "vod" -> readVideo(id, requireTitle(title), item).ifPresent(videos::add);
        case "assign" -> hasAssignments = true;
        default -> {
        }
      }
    }
    return new CourseHome(boards, materials, videos, hasAssignments);
  }

  // 질의응답 게시판에는 학생의 이름이 있어 읽지 않는다. 무엇인지 모르는 게시판도 학생이 쓴 글일 수 있어 읽지 않는다
  private static PostKind toBoardKind(String item, String title) {
    if (item.contains("/ubboard_qna") || QUESTION_BOARD.matcher(title).find()) {
      return null;
    }
    if (item.contains("/ubboard_notice") || NOTICE_BOARD.matcher(title).find()) {
      return PostKind.NOTICE;
    }
    return MATERIAL_BOARD.matcher(title).find() ? PostKind.MATERIAL : null;
  }

  // 볼 기간이 없는 영상은 마감이 없어 모으지 않는다. 이수 표시는 온라인 출석부의 출석과 같다
  private static Optional<Task> readVideo(long id, String title, String item) {
    Matcher period = PERIOD.matcher(item);
    if (!period.find()) {
      return Optional.empty();
    }
    Matcher completion = COMPLETION.matcher(item);
    // 앞의 활동을 마쳐야 열리는 영상에는 이수 표시가 없다. 아직 볼 수 없으니 다 보지 않은 것이다
    Boolean done = completion.find() ? Boolean.valueOf(completion.group(1).matches("y|pass"))
        : item.contains("isrestricted") ? Boolean.FALSE : null;
    return Optional.of(new Task(id, TaskKind.VIDEO, title, toInstant(period.group(1), SECOND), toInstant(period.group(2), SECOND), done));
  }

  static List<Task> readAssignments(String page) {
    // 마감과 제출은 화면의 셋째, 넷째 칸이다
    List<Task> tasks = ROW.matcher(tableOf(page, "generaltable", "과제 목록")).results().flatMap(row -> {
      Matcher link = ASSIGNMENT_LINK.matcher(row.group(1));
      List<String> cells = CELL.matcher(row.group(1)).results().map(it -> text(it.group(1))).toList();
      if (!link.find() || cells.size() < 4) {
        return Stream.empty();
      }
      Matcher due = DATE_TIME.matcher(cells.get(2));
      return Stream.of(new Task(Long.parseLong(link.group(1)), TaskKind.ASSIGNMENT, requireTitle(text(link.group(2))), null,
          due.find() ? toInstant(due.group(), MINUTE) : null, toSubmitted(cells.get(3))));
    }).toList();
    if (tasks.isEmpty()) {
      throw new UnreadableException("과제 목록");
    }
    return tasks;
  }

  private static Boolean toSubmitted(String status) {
    return SUBMITTED.matcher(status).find() ? Boolean.TRUE : NOT_SUBMITTED.matcher(status).find() ? Boolean.FALSE : null;
  }

  static List<Post> readPosts(String page) {
    return ROW.matcher(tableOf(page, "ubboard_table", "게시판")).results().flatMap(row -> {
      Matcher link = ARTICLE_LINK.matcher(row.group(1));
      if (!link.find() || SECRET.matcher(row.group(1)).find()) {
        return Stream.empty();
      }
      List<String> cells = CELL.matcher(row.group(1)).results().map(it -> text(it.group(1))).toList();
      LocalDate postedOn = cells.stream().filter(DATE.asMatchPredicate()).findFirst().map(LocalDate::parse).orElse(null);
      return Stream.of(new Post(Long.parseLong(link.group(1)), "ubboard", requireTitle(text(link.group(2))), postedOn,
          !cells.getFirst().matches("\\d+")));
    }).toList();
  }

  static Article readArticle(String page) {
    int view = page.indexOf("class=\"ubboard_view\"");
    int date = page.indexOf("<div class=\"date\">", Math.max(view, 0));
    int content = page.indexOf("<div class=\"content\">", Math.max(view, 0));
    if (view < 0 || content < 0) {
      throw new UnreadableException("글");
    }
    Matcher postedAt = DATE_TIME.matcher(page);
    Matcher files = ATTACHMENTS.matcher(page.substring(view, content));
    String body = divAt(page, content);
    return new Article(date >= 0 && date < content && postedAt.find(date) && postedAt.start() < content ? toInstant(postedAt.group(), MINUTE) : null,
        toPlainText(body),
        files.find() ? LINK.matcher(files.group(1)).results().map(it -> text(it.group(2))).toList() : List.of(),
        body.toLowerCase().contains("<img"));
  }

  // 태그를 모두 빼서 스크립트와 밖의 이미지가 섞이지 않는다. 줄과 링크 주소는 남긴다
  private static String toPlainText(String html) {
    String linked = LINK.matcher(html.replaceAll("(?is)<!--.*?-->|<(script|style)\\b.*?</\\1>", "").replaceAll("\\s+", " "))
        .replaceAll(link -> Matcher.quoteReplacement(withAddress(link.group(1), link.group(2))));
    String text = linked.replaceAll("(?i)<br[^>]*>|</(?:p|div|li|tr|h[1-6])>", "\n").replaceAll("(?i)<li\\b[^>]*>", "• ").replaceAll("(?i)</t[dh]>", " ");
    return HtmlUtils.htmlUnescape(text.replaceAll("<[^>]*>", "")).replace('\u00a0', ' ')
        .replaceAll("[ \\t]+", " ").replaceAll(" ?\\n ?", "\n").replaceAll("\\n{3,}", "\n\n").strip();
  }

  private static String withAddress(String address, String label) {
    boolean web = address.startsWith("http://") || address.startsWith("https://");
    return !web || text(label).contains(text(address)) ? label : label + " (" + address + ")";
  }

  // 여는 div와 짝이 맞는 곳까지
  private static String divAt(String page, int start) {
    Matcher div = DIV.matcher(page);
    int depth = 0;
    for (int from = start; div.find(from); from = div.end()) {
      depth += div.group(1).isEmpty() ? 1 : -1;
      if (depth == 0) {
        return page.substring(start, div.start());
      }
    }
    throw new UnreadableException("글");
  }

  private static String tableOf(String page, String className, String part) {
    Matcher table = Pattern.compile("<table class=\"" + className + "\\b.*?</table>", Pattern.DOTALL).matcher(page);
    if (!table.find()) {
      throw new UnreadableException(part);
    }
    return table.group();
  }

  private static String requireTitle(String title) {
    if (title.isEmpty()) {
      throw new UnreadableException("제목");
    }
    return title;
  }

  private static Instant toInstant(String text, DateTimeFormatter format) {
    return LocalDateTime.parse(text, format).atZone(SEOUL).toInstant();
  }

  private static String text(String html) {
    return HtmlUtils.htmlUnescape(html.replaceAll("<[^>]+>", " ")).replaceAll("[\\s\\u00a0]+", " ").strip();
  }
}
