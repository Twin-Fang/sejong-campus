package com.twinfang.sejongcampus.academic.infrastructure.client;

import com.twinfang.sejongcampus.academic.core.Graduation;
import com.twinfang.sejongcampus.academic.core.Graduation.Certification;
import com.twinfang.sejongcampus.academic.core.Graduation.Credit;
import com.twinfang.sejongcampus.academic.core.Graduation.RequiredCourse;
import com.twinfang.sejongcampus.academic.core.Graduation.RequiredGroup;
import com.twinfang.sejongcampus.academic.infrastructure.client.SisSession.Screen;
import java.math.BigDecimal;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import org.springframework.stereotype.Component;
import tools.jackson.databind.JsonNode;

// 졸업요건자가진단 화면을 읽는다. 학과마다 다른 기준은 학교가 계산해 준 값을 그대로 쓴다
@Component
class GraduationReader {

  private static final String TOTAL = "TOT_CDT";
  private static final String NOT_TARGET = "비대상";
  private static final Map<String, String> CREDIT_NAMES = names(
      "MAJ_BASE_CDT", "전공기초", "MAJ_REQ_CDT", "전공필수", "MAJ_SEL_CDT", "전공선택",
      "DBL_REQ_CDT", "복수전공 필수", "DBL_SEL_CDT", "복수전공 선택",
      "MNL_REQ_CDT", "연계전공 필수", "MNL_SEL_CDT", "연계전공 선택", "LNK_MNR_CDT", "연계부전공", TOTAL, "총학점");
  private static final Map<String, String> CERTIFICATION_NAMES = names(
      "ENG", "영어", "KOR", "한국어", "PORT", "졸업작품", "EXAM", "졸업시험", "JPN", "일본어", "CHN", "중국어",
      "CLASSICS", "고전독서", "ENGR", "공학인증", "SOFT", "소프트웨어");

  Graduation read(SisSession session) {
    Screen screen = session.open("suh", "SuhJudgeSelf2Q");
    JsonNode student = session.getStudent(screen);
    // 졸업 기준은 입학 연도가 아니라 적용받는 교육과정의 연도를 따른다
    Map<String, String> conditions = Map.of("GDT_JUDGE_CD", "1", "CORS_SCHE_GRP_CD", "0", "TAB_NO", "0",
        "GDT_YEAR", "", "GDT_SMT_CD", "", "YEAR", "", "SMT_CD", "",
        "CURI_YEAR", text(student, "CURI_YEAR"), "CURI_SMT_CD", text(student, "CURI_SMT_CD"));
    Map<String, String> record = Map.of("YEAR", "", "SMT_CD", "", "YEAR_SMT_CD", "", "RECORD_FLAG", "Y", "CURI_TYPE_CD", "");
    JsonNode result = session.search(screen, "doList", conditions, Map.of());
    JsonNode courses = session.search(screen, "doSubList", conditions, Map.of("dm_record", record, "dm_recordCdt", record));
    return new Graduation(toCredits(result.path("dl_cdtList").path(0)), toCertifications(result.path("dl_examList").path(0)),
        toRequiredGroups(courses.path("dl_prefCuriList")));
  }

  private List<Credit> toCredits(JsonNode row) {
    return CREDIT_NAMES.entrySet().stream()
        .map(entry -> toCredit(entry.getValue(), number(row, entry.getKey()), number(row, "GET_" + entry.getKey())))
        .filter(credit -> credit.required().signum() > 0)
        .toList();
  }

  // 부족한 학점은 학교가 복수전공에는 주지 않아 직접 뺀다
  private Credit toCredit(String name, BigDecimal required, BigDecimal earned) {
    return new Credit(name, required, earned, required.subtract(earned).max(BigDecimal.ZERO));
  }

  private List<Certification> toCertifications(JsonNode row) {
    return Stream.of(Map.entry("", ""), Map.entry("MULTI_", "복수전공 "))
        .flatMap(major -> CERTIFICATION_NAMES.entrySet().stream()
            .map(entry -> new Certification(major.getValue() + entry.getValue(), text(row, major.getKey() + entry.getKey()))))
        .filter(certification -> !certification.status().isEmpty() && !NOT_TARGET.equals(certification.status()))
        .toList();
  }

  private List<RequiredGroup> toRequiredGroups(JsonNode rows) {
    return rows.valueStream()
        .collect(Collectors.groupingBy(row -> text(row, "AUTO_MGR_NO"), LinkedHashMap::new, Collectors.toList()))
        .values().stream()
        .map(group -> new RequiredGroup(text(group.getFirst(), "APNT_CURI_CD_NM"), number(group.getFirst(), "APNT_CURI_CNT").intValue(),
            group.stream().map(row -> new RequiredCourse(text(row, "CURI_NO"), text(row, "CURI_NM"))).toList()))
        .toList();
  }

  private String text(JsonNode row, String field) {
    return row.path(field).asString("").strip();
  }

  private BigDecimal number(JsonNode row, String field) {
    return new BigDecimal(text(row, field));
  }

  // 화면에 보여 줄 순서를 지킨다
  private static Map<String, String> names(String... pairs) {
    Map<String, String> names = new LinkedHashMap<>();
    for (int i = 0; i < pairs.length; i += 2) {
      names.put(pairs[i], pairs[i + 1]);
    }
    return names;
  }
}
