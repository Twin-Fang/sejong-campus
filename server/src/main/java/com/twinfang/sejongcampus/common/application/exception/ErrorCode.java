package com.twinfang.sejongcampus.common.application.exception;

import lombok.Getter;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;

@Getter
@RequiredArgsConstructor
public enum ErrorCode {

  INVALID_REQUEST(HttpStatus.BAD_REQUEST, "잘못된 요청입니다"),
  MALFORMED_REQUEST_BODY(HttpStatus.BAD_REQUEST, "요청 본문 형식이 올바르지 않습니다"),
  RESOURCE_NOT_FOUND(HttpStatus.NOT_FOUND, "요청한 대상을 찾을 수 없습니다"),
  METHOD_NOT_ALLOWED(HttpStatus.METHOD_NOT_ALLOWED, "허용되지 않는 요청 방식입니다"),
  UNSUPPORTED_MEDIA_TYPE(HttpStatus.UNSUPPORTED_MEDIA_TYPE, "지원하지 않는 요청 형식입니다"),
  NOT_ACCEPTABLE(HttpStatus.NOT_ACCEPTABLE, "지원하지 않는 응답 형식입니다"),
  INTERNAL_SERVER_ERROR(HttpStatus.INTERNAL_SERVER_ERROR, "서버에 문제가 발생했습니다"),
  UNAUTHORIZED(HttpStatus.UNAUTHORIZED, "로그인한 뒤에 다시 시도해 주세요."),
  FORBIDDEN(HttpStatus.FORBIDDEN, "접근 권한이 없습니다"),
  COMMUNITY_CONSENT_REQUIRED(HttpStatus.FORBIDDEN, "커뮤니티 이용 규칙에 동의하면 볼 수 있어요."),
  COMMUNITY_RESTRICTED(HttpStatus.FORBIDDEN, "이용 제한을 받아 지금은 글과 댓글을 쓸 수 없어요."),
  OWN_CONTENT(HttpStatus.BAD_REQUEST, "다른 학생이 쓴 글에만 할 수 있어요."),
  OWN_PROFILE(HttpStatus.BAD_REQUEST, "다른 학생의 프로필만 신고할 수 있어요."),
  BOARD_NAME_TAKEN(HttpStatus.CONFLICT, "같은 이름의 게시판이 있어요. 다른 이름을 적어 주세요."),
  BOARD_HAS_POSTS(HttpStatus.CONFLICT, "글이 있는 게시판은 지울 수 없어요. 대신 숨길 수 있어요."),
  WRONG_CREDENTIALS(HttpStatus.UNAUTHORIZED, "학번이나 비밀번호가 달라요. 여러 번 틀리면 학교 포털 계정이 잠길 수 있어요."),
  TOO_MANY_ATTEMPTS(HttpStatus.TOO_MANY_REQUESTS, "내일 다시 로그인할 수 있어요. 오늘 쓸 수 있는 3번을 모두 썼어요."),
  ACCOUNT_LOCKED(HttpStatus.LOCKED, "학교 포털 계정이 잠겨 있어요. 포털에서 비밀번호를 다시 설정하면 로그인할 수 있어요."),
  PORTAL_UNAVAILABLE(HttpStatus.SERVICE_UNAVAILABLE, "학교 포털에 연결하지 못했어요. 잠시 뒤 다시 시도해 주세요."),
  SCHOOL_LOGIN_REQUIRED(HttpStatus.PRECONDITION_REQUIRED, "학교와 연결이 끊겼어요. 비밀번호를 넣으면 이어서 할 수 있어요."),
  INVALID_CLASSROOM_TIME(HttpStatus.BAD_REQUEST, "내일부터 30분 단위로 고를 수 있어요. 날짜와 시간을 다시 확인해 주세요."),
  CLASSROOM_TAKEN(HttpStatus.CONFLICT, "방금 다른 사람이 이 시간을 예약했어요. 다른 강의실을 골라 주세요."),
  RESERVATION_UNCONFIRMED(HttpStatus.BAD_GATEWAY, "예약이 됐는지 확인하지 못했어요. 다시 신청하기 전에 내 예약을 먼저 확인해 주세요."),
  LECTURE_OVERLAP(HttpStatus.CONFLICT, "시간이 겹치거나 이미 넣은 과목이 있어요. 시간표를 다시 확인해 주세요."),
  TIMETABLE_LIMIT(HttpStatus.CONFLICT, "시간표는 10개까지 만들 수 있어요."),
  COURSE_NOT_TAKEN(HttpStatus.FORBIDDEN, "내가 들은 과목에만 쓸 수 있어요."),
  INVALID_INSTRUCTOR(HttpStatus.BAD_REQUEST, "교수님을 다시 골라 주세요."),
  CHARGE_DISABLED(HttpStatus.CONFLICT, "지금은 크레딧을 충전할 수 없어요."),
  PAYMENT_MISMATCH(HttpStatus.BAD_REQUEST, "결제 금액이 주문과 달라요. 충전을 처음부터 다시 해 주세요."),
  PAYMENT_REJECTED(HttpStatus.CONFLICT, "결제를 마치지 못했어요. 다른 카드로 다시 시도해 주세요."),
  PAYMENT_UNAVAILABLE(HttpStatus.SERVICE_UNAVAILABLE, "결제 결과를 확인하고 있어요. 결제됐다면 10분 안에 크레딧이 들어와요."),
  NOT_REFUNDABLE(HttpStatus.CONFLICT, "환불할 수 있는 크레딧이 없거나 환불 기간이 지났어요."),
  REFUND_REJECTED(HttpStatus.CONFLICT, "결제사가 환불을 받아 주지 않았어요. 크레딧은 그대로 있어요."),
  REFUND_PENDING(HttpStatus.SERVICE_UNAVAILABLE, "환불을 확인하고 있어요. 조금 뒤에 결제 내역을 다시 봐 주세요."),
  EXAM_ALREADY_OWNED(HttpStatus.CONFLICT, "이미 산 자료예요. 다시 사지 않아도 받을 수 있어요."),
  EXAM_NOT_OWNED(HttpStatus.FORBIDDEN, "자료를 산 학생만 좋아요를 누를 수 있어요."),
  EXAM_ALREADY_REMOVED(HttpStatus.CONFLICT, "이미 삭제를 확정하고 환불한 자료예요."),
  EXAM_SALE_SUSPENDED(HttpStatus.FORBIDDEN, "족보 판매가 정지됐어요. 산 자료는 계속 받을 수 있어요."),
  TOO_MANY_TAKEDOWNS(HttpStatus.TOO_MANY_REQUESTS, "하루에 5건까지 요청할 수 있어요. 내일 다시 요청해 주세요."),
  REVIEW_ALREADY_WRITTEN(HttpStatus.CONFLICT, "이 과목에는 이미 강의평을 썼어요. 쓴 글을 고칠 수 있어요."),
  AI_UNAVAILABLE(HttpStatus.SERVICE_UNAVAILABLE, "지금은 답을 만들지 못했어요. 잠시 뒤 다시 시도해 주세요."),
  MEMBER_SUSPENDED(HttpStatus.FORBIDDEN, "이용이 정지된 계정이에요. 정지가 끝나면 다시 로그인할 수 있어요."),
  STUDENT_ID_MISMATCH(HttpStatus.BAD_REQUEST, "학번이 달라요. 탈퇴시킬 회원의 학번을 다시 확인해 주세요."),
  PUSH_UNAVAILABLE(HttpStatus.SERVICE_UNAVAILABLE, "지금은 알림을 보내지 못했어요. 잠시 뒤 다시 시도해 주세요."),
  TICKET_EXPIRED(HttpStatus.GONE, "시간이 지나 처음부터 다시 해야 해요. 다시 로그인해 주세요."),
  INVALID_SIGNUP(HttpStatus.BAD_REQUEST, "고른 내용을 다시 확인해 주세요."),
  ADMIN_WRONG_CREDENTIALS(HttpStatus.UNAUTHORIZED, "아이디나 비밀번호가 달라요."),
  ADMIN_TOO_MANY_ATTEMPTS(HttpStatus.TOO_MANY_REQUESTS, "너무 많이 시도했어요. 10분 뒤에 다시 시도해 주세요."),
  INVALID_SETTING_VALUE(HttpStatus.BAD_REQUEST, "설정 값을 다시 확인해 주세요."),
  SETTINGS_KEY_MISSING(HttpStatus.BAD_REQUEST, "서버에 암호화 키가 없어 비밀 값을 저장할 수 없어요."),
  MISSION_EVENT_CLOSED(HttpStatus.CONFLICT, "끝난 이벤트예요."),
  MISSION_CODE_WRONG(HttpStatus.BAD_REQUEST, "코드가 달라요."),
  MISSION_CODE_LOCKED(HttpStatus.TOO_MANY_REQUESTS, "코드를 여러 번 틀렸어요. 10분 뒤에 다시 넣어 주세요."),
  INSUFFICIENT_CREDIT(HttpStatus.CONFLICT, "남은 크레딧보다 많이 쓸 수 없어요."),
  EMPTY_FILE(HttpStatus.BAD_REQUEST, "내용이 있는 파일을 올려 주세요."),
  FILE_TOO_LARGE(HttpStatus.CONTENT_TOO_LARGE, "파일이 너무 커요. 크기를 줄여서 다시 올려 주세요."),
  UNSUPPORTED_FILE_TYPE(HttpStatus.BAD_REQUEST, "올릴 수 있는 형식인지 확인해 주세요."),
  FILE_CONTENT_MISMATCH(HttpStatus.BAD_REQUEST, "파일 내용이 확장자와 달라요. 원래 형식으로 저장한 뒤 다시 올려 주세요."),
  FILE_NAME_TOO_LONG(HttpStatus.BAD_REQUEST, "파일 이름을 255자 이하로 줄여 주세요."),
  TOO_MANY_FILES(HttpStatus.BAD_REQUEST, "붙일 수 있는 파일 수를 넘었어요."),
  TOO_MANY_UPLOADS(HttpStatus.TOO_MANY_REQUESTS, "하루에 올릴 수 있는 파일을 모두 올렸어요. 내일 다시 올려 주세요."),
  FILE_NOT_USABLE(HttpStatus.BAD_REQUEST, "파일을 다시 올려 주세요."),
  FILE_IN_USE(HttpStatus.CONFLICT, "글에 붙인 파일이에요. 글을 고쳐서 빼 주세요."),
  TOO_MANY_SHOWCASES(HttpStatus.BAD_REQUEST, "서비스는 10개까지 알릴 수 있어요. 쓰지 않는 서비스를 지운 뒤 다시 시도해 주세요."),
  SHOWCASE_CHANGED(HttpStatus.CONFLICT, "그사이 내용이 바뀌었어요. 화면을 새로 고친 뒤 다시 확인해 주세요.");

  private final HttpStatus httpStatus;
  private final String message;
}
