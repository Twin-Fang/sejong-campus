package com.twinfang.sejongcampus.classroom.infrastructure.client;

import com.twinfang.sejongcampus.academic.infrastructure.client.SisSession;
import com.twinfang.sejongcampus.classroom.core.Classroom;
import com.twinfang.sejongcampus.classroom.core.ClassroomSlot;
import com.twinfang.sejongcampus.classroom.core.Reservation;
import com.twinfang.sejongcampus.classroom.core.ReservationForm;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.Stream;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;
import tools.jackson.databind.JsonNode;

// 학사정보시스템 학생서비스의 시설물사용신청 화면. 다른 예약자의 정보가 담긴 요청은 보내지 않는다
@Slf4j
@Component
public class ClassroomClient {

  private static final String SYSTEM = "GAM";
  private static final String PROGRAM = "PSTD00201";
  private static final String CAMPUS = "GAB002001";
  private static final String CLASSROOM_TYPE = "GAI008001";
  private static final String APPROVED = "GAI041010";
  private static final String REQUESTED = "GAI041001";
  private static final String AUTO_APPROVED = "GAI042002";
  private static final DateTimeFormatter DATE = DateTimeFormatter.BASIC_ISO_DATE;
  private static final DateTimeFormatter TIME = DateTimeFormatter.ofPattern("HHmm");
  private static final Map<DayOfWeek, String> WEEKDAY_FIELDS = Map.of(
      DayOfWeek.MONDAY, "MON_YN", DayOfWeek.TUESDAY, "TUE_YN", DayOfWeek.WEDNESDAY, "WED_YN",
      DayOfWeek.THURSDAY, "THU_YN", DayOfWeek.FRIDAY, "FRI_YN");
  // 화면이 비워 보내는 칸. 빠지면 학교 화면과 다른 요청이 된다
  private static final List<String> BLANK_FIELDS = List.of(
      "NO", "USE_APPLY_NO", "FACILITY_NM", "USE_BGN_TIME", "USE_FSHTM", "CBLE_MIC_QTY", "WRLESS_MIC_QTY", "ETC", "USE_FEE",
      "RECA_CAUSE", "REG_DTTM", "CHG_DTTM", "FILE_DETAIL_NO", "ATTACH_FILE_NO", "SCH_PROF_OBJ_FLAG", "USE_DAY", "ELEC_TBL_FLAG",
      "TREAT_STATUS_NM", "ELEC_DOC_REL_NO", "OTSD_EQM_USE_FLAG", "DIRECT_APRV_YN", "TREAT_STATUS", "PHONE_NO", "ROOM");

  public List<Classroom> findFree(SisSession session, ClassroomSlot slot) {
    return findFreeRows(session, open(session), slot).stream().map(this::toClassroom)
        .sorted(Comparator.comparingInt(Classroom::capacity).thenComparing(Classroom::building).thenComparing(Classroom::room)).toList();
  }

  // 기간은 쓰는 날이 아니라 신청한 날이다
  public List<Reservation> getReservations(SisSession session, LocalDate from, LocalDate to) {
    return getReservations(session, open(session), from, to);
  }

  // 강의실 정보는 화면에서 받지 않고 학교에서 다시 읽는다. 보낸 뒤에는 결과를 모르더라도 다시 보내지 않는다
  public Reservation reserve(SisSession session, String classroomId, ClassroomSlot slot, ReservationForm form, LocalDate today) {
    Map<String, String> screen = open(session);
    JsonNode room = findFreeRows(session, screen, slot).stream()
        .filter(row -> classroomId.equals(text(row, "FACILITY_MNGT_NO"))).findFirst()
        .filter(row -> isStillFree(session, screen, row, slot))
        .orElseThrow(() -> new CustomException(ErrorCode.CLASSROOM_TAKEN));
    try {
      session.request("/gam/gam/gai/GaiUsmnIua/doSaveInstUseAply.do", screen,
          Map.of("dl_main", List.of(toApplication(session, room, slot, form))));
      return findReserved(session, screen, room, slot, today);
    } catch (RuntimeException e) {
      log.warn("강의실 예약 결과를 확인하지 못했습니다: {}", e.getClass().getSimpleName());
      throw new CustomException(ErrorCode.RESERVATION_UNCONFIRMED);
    }
  }

  // 자정을 넘기며 신청해도 찾도록 하루 전부터 본다
  private Reservation findReserved(SisSession session, Map<String, String> screen, JsonNode room, ClassroomSlot slot, LocalDate today) {
    return getReservations(session, screen, today.minusDays(1), today.plusDays(1)).stream()
        .filter(it -> it.building().equals(building(room)) && it.room().equals(room(room)) && it.date().equals(slot.date())
            && it.start().equals(slot.start()) && it.end().equals(slot.end()))
        .max(Comparator.comparing(Reservation::number)).orElseThrow();
  }

  private Map<String, String> open(SisSession session) {
    return session.openScreen(SYSTEM, PROGRAM);
  }

  private List<JsonNode> findFreeRows(SisSession session, Map<String, String> screen, ClassroomSlot slot) {
    Map<String, String> search = new LinkedHashMap<>();
    Stream.of("BLD_NO", "ROOM_NO", "USE_DAY", "BLD_NM", "ROOM_NM", "FACILITY_NM", "ROOM_ABBT", "DIRECT_YN", "TIME_FROM", "TIME_TO",
        "USE_TIME_1", "USE_TIME_2", "TAB_IDX").forEach(field -> search.put(field, ""));
    search.put("PLACE_DIV_CD", CAMPUS);
    search.put("STATUS_DIV_CD", text(session.serviceUser(), "STATUS_DIV_CD"));
    search.put("INST_TP_CD", CLASSROOM_TYPE);
    search.put("USE_DT_S", DATE.format(slot.date()));
    search.put("USE_DT_E", DATE.format(slot.date()));
    search.put("BGN_TIME_HOUR", hour(slot.start()));
    search.put("BGN_TIME_MIN", minute(slot.start()));
    search.put("FSHTM_HOUR", hour(slot.end()));
    search.put("FSHTM_MIN", minute(slot.end()));
    return session.request("/gam/gam/gai/GaiPopuInst/doListInst.do", screen, Map.of("dm_search", search))
        .path("dl_main").valueStream().filter(row -> isBookable(row, slot)).toList();
  }

  // 학교 화면이 강의실을 고를 때 막는 조건과 같다
  private boolean isBookable(JsonNode row, ClassroomSlot slot) {
    String date = DATE.format(slot.date());
    boolean blocked = !text(row, "RENTAL_N_DAY_S4").isEmpty()
        && date.compareTo(text(row, "RENTAL_N_DAY_S4")) >= 0 && date.compareTo(text(row, "RENTAL_N_DAY_E4")) <= 0;
    boolean weekdayLimited = WEEKDAY_FIELDS.values().stream().anyMatch(field -> isYes(row, field));
    String weekday = WEEKDAY_FIELDS.get(slot.date().getDayOfWeek());
    // 빌릴 수 있다고 표시해 두고 안내 글에만 대여불가라고 적은 강의실이 있다
    return isYes(row, "USE_FLAG") && !text(row, "REMARK").contains("대여불가") && !blocked && !isYes(row, "HOLI_RENT_YN")
        && (!weekdayLimited || (weekday != null && isYes(row, weekday)))
        && slot.people() >= row.path("MIN_USE_NMPR").asInt(0) && slot.people() <= row.path("MAX_ADMT_NMPR").asInt(0)
        && TIME.format(slot.start()).compareTo(text(row, "USE_TIME_1")) >= 0 && TIME.format(slot.end()).compareTo(text(row, "USE_TIME_2")) <= 0;
  }

  private boolean isStillFree(SisSession session, Map<String, String> screen, JsonNode room, ClassroomSlot slot) {
    Map<String, String> search = new LinkedHashMap<>(toPeriod(slot));
    search.put("PLACE_DIV_CD", CAMPUS);
    search.put("BLD_NO", text(room, "BLD_NO"));
    search.put("ROOM_NO", text(room, "ROOM_NO"));
    search.put("USE_DAY", "");
    search.put("USE_APPLY_NO", "");
    JsonNode count = session.request("/gam/gam/gai/GaiUsmnIua/doListUseTimeCheck.do", screen, Map.of("dm_searchTime", search))
        .path("dl_useTimeChk").path(0).path("RETN_CNT");
    return !count.isMissingNode() && count.asInt(1) == 0;
  }

  private Map<String, Object> toApplication(SisSession session, JsonNode room, ClassroomSlot slot, ReservationForm form) {
    JsonNode user = session.serviceUser();
    boolean autoConfirmed = isYes(room, "ELEC_APRV_YN");
    String[] phone = form.phone().split("-");
    Map<String, Object> row = new LinkedHashMap<>();
    BLANK_FIELDS.forEach(field -> row.put(field, ""));
    row.putAll(toPeriod(slot));
    Stream.of("FACILITY_MNGT_NO", "BLD_NO", "BLD_NM", "ROOM_NO", "ROOM_NM", "ROOM_ABBT", "MATDT", "INST_TP_CD", "ELEC_APRV_YN")
        .forEach(field -> row.put(field, text(room, field)));
    row.put("PLACE_DIV_CD", CAMPUS);
    row.put("MAX_ADMT_NMPR", room.path("MAX_ADMT_NMPR").asInt());
    row.put("MIN_USE_NMPR", room.path("MIN_USE_NMPR").asInt());
    row.put("CBLE_MIC_QNT", String.valueOf(room.path("CBLE_MIC_QNT").asInt(0)));
    row.put("WRLESS_MIC_QNT", String.valueOf(room.path("WRLESS_MIC_QNT").asInt(0)));
    row.put("APPLCNT_DIV_CD", text(user, "STATUS_DIV_CD"));
    Stream.of("APPLCNT", "REG_ID", "CHG_ID").forEach(field -> row.put(field, session.studentId()));
    row.put("APPLCNT_NM", text(user, "USER_NM"));
    row.put("PSTN_DEPT_NO", text(user, "DEPT_NO"));
    row.put("PSTN_DEPT_NM", text(user, "DEPT_NM"));
    row.put("PHONE_1", phone[0]);
    row.put("PHONE_2", phone[1]);
    row.put("PHONE_3", phone[2]);
    row.put("USE_NMPR", String.valueOf(slot.people()));
    row.put("USE_PURP", form.purpose());
    row.put("PSTN_ASO_NM", form.organization());
    row.put("MAP_PROF_NM", form.professor());
    Stream.of("CDYSM_FLAG", "LGHT_FLAG", "BMPRJT_YN", "ELEC_TBL_USE_FLAG", "OUTLND_ATNDNC_FLAG", "HAK_LINK_YN").forEach(field -> row.put(field, "N"));
    row.put("MATDT_CONF_FLAG", "Y");
    // 바로 확정할지는 학교가 강의실마다 정해 둔 값을 그대로 따른다
    row.put("TREAT_STATUS_CD", autoConfirmed ? APPROVED : REQUESTED);
    if (autoConfirmed) {
      row.put("TREAT_STATUS", AUTO_APPROVED);
    }
    row.put("CHECK_ROW", "1");
    row.put("UPD_FLAG", "1");
    row.put("rowStatus", "C");
    return row;
  }

  private List<Reservation> getReservations(SisSession session, Map<String, String> screen, LocalDate from, LocalDate to) {
    Map<String, String> search = new LinkedHashMap<>();
    Stream.of("INST_DIV_CD", "FACILITY_NM", "USE_BGN_TIME_1", "USE_BGN_TIME_2", "USE_FSHTM_1", "USE_FSHTM_2", "BLD_NO", "BLD_NM",
        "ROOM_NO", "ROOM_NM", "SEQ", "USE_APPLY_NO", "DIRECT_YN").forEach(field -> search.put(field, ""));
    search.put("PLACE_DIV_CD", CAMPUS);
    search.put("USE_BGN_DT", DATE.format(from));
    search.put("USE_END_DT", DATE.format(to));
    search.put("OBJ_FLAG", "STU");
    search.put("USER_ID", session.studentId());
    search.put("PGM_NM", "GaiNoticePop");
    search.put("USE_FLAG", "Y");
    return session.request("/gam/gam/gai/GaiUsmnIua/doListInstUseAply.do", screen, Map.of("dm_search", search))
        .path("dl_main").valueStream()
        .filter(row -> session.studentId().equals(text(row, "APPLCNT")) && CLASSROOM_TYPE.equals(text(row, "INST_TP_CD")))
        .map(this::toReservation).toList();
  }

  private Classroom toClassroom(JsonNode row) {
    String remark = text(row, "REMARK");
    return new Classroom(text(row, "FACILITY_MNGT_NO"), building(row), room(row), row.path("MAX_ADMT_NMPR").asInt(),
        isYes(row, "ELEC_APRV_YN"), remark.isEmpty() ? null : remark);
  }

  // 학교가 처리 상태를 비워 보내는 일이 많아, 그때는 바로 확정하는 강의실인지로 정한다
  private Reservation toReservation(JsonNode row) {
    String status = text(row, "TREAT_STATUS_CD");
    return new Reservation(text(row, "USE_APPLY_NO"), status.isEmpty() ? isYes(row, "ELEC_APRV_YN") : APPROVED.equals(status),
        building(row), room(row), LocalDate.parse(text(row, "USE_BGN_DT"), DATE),
        LocalTime.parse(text(row, "USE_BGN_TIME")), LocalTime.parse(text(row, "USE_FSHTM")), row.path("USE_NMPR").asInt(),
        text(row, "USE_PURP"), text(row, "PSTN_ASO_NM"), text(row, "MAP_PROF_NM"),
        String.join("-", text(row, "PHONE_1"), text(row, "PHONE_2"), text(row, "PHONE_3")),
        text(row, "APPLCNT"), text(row, "APPLCNT_NM"), text(row, "PSTN_DEPT_NM"));
  }

  private static Map<String, String> toPeriod(ClassroomSlot slot) {
    String date = DATE.format(slot.date());
    return Map.of("USE_BGN_DT", date, "USE_END_DT", date,
        "USE_BGN_TIME_1", hour(slot.start()), "USE_BGN_TIME_2", minute(slot.start()),
        "USE_FSHTM_1", hour(slot.end()), "USE_FSHTM_2", minute(slot.end()));
  }

  // 예: "군자관 (강의실)" → "군자관"
  private static String building(JsonNode row) {
    return text(row, "BLD_NM").replaceFirst("\\s*\\(.*", "");
  }

  // 예: "군106" → "106"
  private static String room(JsonNode row) {
    return text(row, "ROOM_ABBT").replaceFirst("^[가-힣]+", "");
  }

  private static String hour(LocalTime time) {
    return TIME.format(time).substring(0, 2);
  }

  private static String minute(LocalTime time) {
    return TIME.format(time).substring(2);
  }

  private static boolean isYes(JsonNode row, String field) {
    return "Y".equals(text(row, field));
  }

  private static String text(JsonNode row, String field) {
    return row.path(field).asString("").strip();
  }
}
