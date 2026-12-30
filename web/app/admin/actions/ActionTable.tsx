import { Table } from "@mantine/core";
import type { AdminAction } from "@/lib/api";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";

const TYPE: Record<string, string> = { VIEW: "회원 정보를 봤어요", SUSPEND: "정지했어요", LIFT: "정지를 풀었어요", WITHDRAW: "탈퇴시켰어요", RESET_QUESTIONS: "질문 횟수를 초기화했어요", LOGIN_UNLOCK: "로그인 제한을 풀었어요", PUSH_TEST: "테스트 푸시를 보냈어요", ALERT_CONTACT_UPDATE: "관리자 알림 받는 사람을 바꿨어요",
  APP_ADMIN_ADD: "관리자로 등록했어요", APP_ADMIN_REMOVE: "관리자에서 뺐어요", APP_ADMIN_PERMISSIONS_CHANGE: "관리자의 권한을 바꿨어요", APP_ADMIN_OWNER_CHANGE: "최고 관리자로 정했어요",
  EXAM_REMOVE: "족보를 삭제했어요", EXAM_HIDE: "족보를 숨겼어요", EXAM_RESTORE: "족보를 문제없음으로 뒀어요",
  EXAM_REFUND_APPROVE: "족보 환불 요청을 승인했어요", EXAM_REFUND_REJECT: "족보 환불 요청을 거절했어요",
  EXAM_BLOCK_KEEP: "다시 올린 족보를 막은 대로 뒀어요", EXAM_BLOCK_ALLOW: "막은 족보를 올릴 수 있게 했어요", EXAM_SIMILAR_DISMISS: "비슷한 족보를 문제없음으로 뒀어요",
  CHAT_VIEW: "채팅 대화를 봤어요", CHAT_HIDE: "채팅 메시지를 숨겼어요", CHAT_RESTORE: "채팅 메시지를 다시 보이게 했어요", CHAT_DISMISS: "채팅 신고를 문제없음으로 뒀어요",
  POST_HIDE: "커뮤니티 글을 숨겼어요", POST_RESTORE: "커뮤니티 글을 다시 보이게 했어요", POST_DISMISS: "커뮤니티 글 신고를 문제없음으로 뒀어요",
  COMMENT_HIDE: "댓글을 숨겼어요", COMMENT_RESTORE: "댓글을 다시 보이게 했어요", COMMENT_DISMISS: "댓글 신고를 문제없음으로 뒀어요",
  FEED_POST_HIDE: "피드 글을 숨겼어요", FEED_POST_RESTORE: "피드 글을 다시 보이게 했어요", FEED_POST_DISMISS: "피드 글 신고를 문제없음으로 뒀어요", FEED_POST_DELETE: "피드 글을 지웠어요",
  FEED_COMMENT_HIDE: "피드 댓글을 숨겼어요", FEED_COMMENT_RESTORE: "피드 댓글을 다시 보이게 했어요", FEED_COMMENT_DISMISS: "피드 댓글 신고를 문제없음으로 뒀어요", FEED_COMMENT_DELETE: "피드 댓글을 지웠어요",
  STORY_HIDE: "스토리를 숨겼어요", STORY_RESTORE: "스토리를 다시 보이게 했어요", STORY_DISMISS: "스토리 신고를 문제없음으로 뒀어요", STORY_DELETE: "스토리를 지웠어요",
  STORY_ANSWER_HIDE: "스토리 질문의 답을 숨겼어요", STORY_ANSWER_RESTORE: "스토리 질문의 답을 다시 보이게 했어요", STORY_ANSWER_DISMISS: "스토리 질문의 답 신고를 문제없음으로 뒀어요", STORY_ANSWER_DELETE: "스토리 질문의 답을 지웠어요",
  GAME_ROOM_CLOSE: "미니게임의 방을 닫았어요", GAME_ROOM_DISMISS: "미니게임의 방 신고를 문제없음으로 뒀어요",
  QUIZ_HIDE: "퀴즈를 숨겼어요", QUIZ_RESTORE: "퀴즈를 되돌렸어요", QUIZ_DISMISS: "퀴즈 신고를 문제없음으로 뒀어요", QUIZ_ROOM_CLOSE: "퀴즈 방을 닫았어요", QUIZ_ROOM_DISMISS: "퀴즈 방 신고를 문제없음으로 뒀어요",
  STUDY_REMOVE: "공부 기록을 지웠어요", STUDY_RESTORE: "공부 기록을 되돌렸어요", STUDY_EXCLUDE: "공부 순위에서 뺐어요", STUDY_INCLUDE: "공부 순위에 되돌렸어요",
  MCP_DISCONNECT: "AI 연결을 끊었어요",
  GATHER_HIDE: "같이 하기의 글을 숨겼어요", GATHER_RESTORE: "같이 하기의 글을 다시 보이게 했어요", GATHER_DISMISS: "같이 하기의 글 신고를 문제없음으로 뒀어요", GATHER_CLOSE: "같이 하기의 모집을 끝냈어요",
  MARKET_HIDE: "장터 글을 숨겼어요", MARKET_RESTORE: "장터 글을 다시 보이게 했어요", MARKET_DISMISS: "장터 글 신고를 문제없음으로 뒀어요",
  COURSE_REVIEW_HIDE: "강의평을 숨겼어요", COURSE_REVIEW_RESTORE: "강의평을 다시 보이게 했어요", COURSE_REVIEW_DISMISS: "강의평 신고를 문제없음으로 뒀어요",
  PROFILE_HIDE: "프로필을 숨겼어요", PROFILE_RESTORE: "프로필을 다시 보이게 했어요", PROFILE_DISMISS: "프로필 신고를 문제없음으로 뒀어요", PROFILE_PHOTO_DELETE: "프로필 사진을 지웠어요",
  ANSWER_REPORT_OPEN: "AI 답변 신고를 처리 전으로 돌렸어요", ANSWER_REPORT_RESOLVED: "AI 답변 신고를 처리했어요", ANSWER_REPORT_DISMISSED: "AI 답변 신고를 문제없음으로 뒀어요",
  CREDIT_GIVE: "크레딧을 줬어요", CREDIT_TAKE: "크레딧을 회수했어요", PAYMENT_REFUND: "결제를 환불했어요", INVITE_TAKE_BACK: "친구 초대 크레딧을 회수했어요",
  CLUB_MEMBER_ADD: "동아리 부원으로 넣었어요", CLUB_MEMBER_REMOVE: "동아리 부원에서 뺐어요", CLUB_JOIN_APPROVE: "동아리 가입 신청을 승인했어요", CLUB_JOIN_REJECT: "동아리 가입 신청을 거절했어요", CLUB_MANAGER_REMOVE: "동아리 운영진에서 뺐어요", ENTRY_GROUP_MANAGER_ADD: "행사 단체를 맡겼어요", ENTRY_GROUP_MANAGER_REMOVE: "행사 단체를 맡은 사람에서 뺐어요",
  OFFICIAL_LEADER_CHANGE: "공식 계정의 대표를 정했어요", OFFICIAL_OPERATOR_ADD: "공식 계정의 운영자로 넣었어요", OFFICIAL_OPERATOR_REMOVE: "공식 계정의 운영자에서 뺐어요",
  CLUB_APPLICATION_APPROVED: "동아리 운영진 신청을 승인했어요", CLUB_APPLICATION_REJECTED: "동아리 운영진 신청을 돌려보냈어요",
  CLUB_MANAGER_CHANGE: "동아리 운영진의 권한을 정했어요", CLUB_ROSTER_EDIT: "동아리 명부를 고쳤어요", CLUB_ROSTER_PHONE: "동아리 명부의 전화번호를 고쳤어요", CLUB_ROSTER_RESET: "동아리 명부를 학교 정보로 되돌렸어요", CLUB_ROSTER_RESOLVE: "동아리 명부의 고칠 점을 끝냈어요",
  CLUB_RECRUIT_VIEW: "동아리 지원서를 봤어요", CLUB_RECRUIT_DECIDE: "동아리 지원서의 합격 여부를 정했어요", CLUB_RECRUIT_MEMO: "동아리 지원서의 메모를 고쳤어요",
  SHOP_REVIEW_HIDE: "가게의 한 줄 평을 숨겼어요", SHOP_REVIEW_RESTORE: "가게의 한 줄 평을 되돌렸어요", SHOP_REVIEW_DISMISS: "가게의 한 줄 평 신고를 문제없음으로 뒀어요",
  SUPPORT_MESSAGE: "세종캠퍼스 이름으로 메시지를 보냈어요",
  INQUIRY_OPEN: "문의를 처리 전으로 돌렸어요", INQUIRY_IN_PROGRESS: "문의를 처리 중으로 바꿨어요", INQUIRY_DONE: "문의를 처리함으로 바꿨어요", INQUIRY_ANSWER: "문의에 답변했어요",
  SHOWCASE_PENDING: "세종 앱 모음 신청을 처리 전으로 돌렸어요", SHOWCASE_APPROVED: "세종 앱 모음에 공개했어요", SHOWCASE_REJECTED: "세종 앱 모음 신청을 돌려보냈어요", SHOWCASE_HIDDEN: "세종 앱 모음에서 숨겼어요",
  SHOWCASE_AD_CREATE: "세종 앱 모음 광고를 넣었어요", SHOWCASE_AD_UPDATE: "세종 앱 모음 광고 기간을 바꿨어요", SHOWCASE_AD_DELETE: "세종 앱 모음 광고를 지웠어요" };

/** 학생이 없는 일 */
const SITE_TYPE: Record<string, string> = {
  // 관리자가 만든 이모티콘과 학생 소식은 학생이 없다
  STUDENT_NEWS_CREATE: "학생 소식을 만들었어요", STUDENT_NEWS_UPDATE: "학생 소식을 고쳤어요", STUDENT_NEWS_APPROVE: "학생 소식을 승인했어요", STUDENT_NEWS_REJECT: "학생 소식을 돌려보냈어요", STUDENT_NEWS_TAKE_DOWN: "학생 소식을 내렸어요",
  STUDENT_NEWS_RESTORE: "학생 소식을 되돌렸어요", STUDENT_NEWS_DELETE: "학생 소식을 지웠어요", STUDENT_NEWS_PURGE: "학생 소식을 완전히 지웠어요", STUDENT_NEWS_REPORT_DISMISS: "학생 소식 신고를 문제없음으로 뒀어요",
  EMOTICON_CREATE: "이모티콘을 만들었어요", EMOTICON_UPDATE: "이모티콘을 고쳤어요", EMOTICON_APPROVED: "이모티콘을 공개했어요", EMOTICON_REJECTED: "이모티콘 신청을 돌려보냈어요", EMOTICON_CLOSED: "이모티콘을 내렸어요", EMOTICON_BLOCKED: "이모티콘을 막았어요",
  BOARD_CREATE: "게시판을 만들었어요", BOARD_UPDATE: "게시판을 고쳤어요", BOARD_HIDE: "게시판을 숨겼어요", BOARD_RESTORE: "게시판을 다시 보이게 했어요", BOARD_REORDER: "게시판 순서를 바꿨어요", BOARD_DELETE: "게시판을 지웠어요",
  CLUB_CREATE: "동아리를 만들었어요", CLUB_UPDATE: "동아리 정보를 고쳤어요", CREDIT_GIVE_ALL: "모든 학생에게 크레딧을 줬어요",
  CLUB_INVITE_CREATE: "동아리 초대 링크를 만들었어요", CLUB_INVITE_DELETE: "동아리 초대 링크를 지웠어요", CLUB_JOIN_OPEN: "동아리 가입 신청 받기를 켰어요", CLUB_JOIN_CLOSE: "동아리 가입 신청 받기를 껐어요", CLUB_ROSTER_ASK: "동아리 명부 확인을 부탁했어요", CLUB_ROSTER_DOWNLOAD: "동아리 명부를 내려받았어요",
  CLUB_NOTICE_CREATE: "동아리 공지를 보냈어요", CLUB_NOTICE_UPDATE: "동아리 공지를 고쳤어요", CLUB_NOTICE_DELETE: "동아리 공지를 지웠어요", CLUB_NOTICE_REMIND: "동아리 공지를 다시 알렸어요",
  CLUB_EVENT_CREATE: "동아리 행사를 만들었어요", CLUB_EVENT_UPDATE: "동아리 행사를 고쳤어요", CLUB_EVENT_CANCEL: "동아리 행사를 취소했어요", CLUB_EVENT_DELETE: "동아리 행사를 지웠어요", CLUB_EVENT_REMIND: "동아리 행사를 다시 알렸어요",
  CLUB_EVENT_FILE_VIEW: "행사 신청서의 송금 캡처나 사진을 열었어요", CLUB_EVENT_FEE_CHANGE: "행사 참가비 상태를 바꿨어요", CLUB_EVENT_APPLICATION_CANCEL: "행사 신청을 취소했어요", CLUB_EVENT_FEE_REMIND: "참가비를 내지 않은 사람에게 다시 알렸어요", CLUB_EVENT_DOWNLOAD: "행사 신청서를 엑셀로 받았어요",
  CLUB_EVENT_INVITE: "동아리 행사에 다른 동아리를 초대했어요", CLUB_EVENT_CLUB_REMOVE: "동아리 행사에서 다른 동아리를 뺐어요", CLUB_EVENT_ACCEPT: "함께 여는 행사의 초대를 받아들였어요", CLUB_EVENT_DECLINE: "함께 여는 행사의 초대를 거절했어요",
  CLUB_POLL_CREATE: "동아리 투표를 만들었어요", CLUB_POLL_UPDATE: "동아리 투표를 고쳤어요", CLUB_POLL_CLOSE: "동아리 투표를 마감했어요", CLUB_POLL_DELETE: "동아리 투표를 지웠어요", CLUB_POLL_REMIND: "동아리 투표를 다시 알렸어요",
  CLUB_GUIDE_SEND: "동아리 회장단에게 안내를 보냈어요", CLUB_GUIDE_REMIND: "동아리 회장단에게 안내를 다시 알렸어요", CLUB_GUIDE_DELETE: "동아리 회장단에게 보낸 안내를 지웠어요",
  CLUB_LEADER_ROOM_CREATE: "동아리 회장단과 채팅방을 열었어요", CLUB_LEADER_ROOM_MESSAGE: "동아리 회장단에게 메시지를 보냈어요", CLUB_LEADER_ROOM_CLOSE: "동아리 회장단과의 채팅방을 닫았어요",
  // 관리자가 쓴 글은 학생이 없다
  CLUB_POST_HIDE: "동아리 글을 숨겼어요", CLUB_POST_RESTORE: "동아리 글을 다시 보이게 했어요",
  CLUB_POST_CREATE: "동아리 글을 올렸어요", CLUB_POST_UPDATE: "동아리 글을 고쳤어요", CLUB_POST_DELETE: "동아리 글을 지웠어요", CLUB_RECRUIT_SEND: "동아리 지원 결과를 보냈어요", CLUB_RECRUIT_DOWNLOAD: "동아리 지원서를 내려받았어요",
  CLUB_INTERVIEW_OPEN: "동아리 면접 시간을 열거나 고쳤어요", CLUB_INTERVIEW_REMIND: "면접 시간을 고르지 않은 학생에게 다시 알렸어요", CLUB_INTERVIEW_PLAN: "동아리 면접 시간표를 짰어요", CLUB_INTERVIEW_MOVE: "동아리 면접 시간을 옮겼어요", CLUB_INTERVIEW_KEEP: "동아리 면접 시간을 그대로 뒀어요", CLUB_INTERVIEW_CONFIRM: "동아리 면접 시간을 알렸어요",
  NOTICE_CORRECT: "공지의 분야나 신청 기간을 고쳤어요", NOTICE_REVIEW_FIXED: "의심 공지를 수정함으로 뒀어요", NOTICE_REVIEW_DISMISSED: "의심 공지를 문제없음으로 뒀어요",
  ENTRY_GROUP_CREATE: "행사 단체를 등록했어요", ENTRY_GROUP_UPDATE: "행사 단체 이름을 바꿨어요", ENTRY_EVENT_CANCEL: "행사를 취소했어요",
  CAMPUS_EVENT_UPDATE: "행사의 건물이나 표시를 바꿨어요", CURRICULUM_UPLOAD: "수강편람을 올렸어요", COURSE_ALIAS_UPDATE: "과목 별칭을 고쳤어요", SERVICE_MESSAGE_SEND: "서비스 공지를 보냈어요",
  PROMOTION_CREATE: "경품 이벤트를 만들었어요", PROMOTION_UPDATE: "경품 이벤트를 고쳤어요", PROMOTION_STOP: "경품 이벤트를 멈췄어요", PROMOTION_RESUME: "경품 이벤트를 다시 열었어요", PROMOTION_GIFTICON_ADD: "기프티콘을 올렸어요", PROMOTION_GIFTICON_REMOVE: "기프티콘을 뺐어요",
  PROMOTION_REDRAW: "당첨을 취소하고 다시 뽑게 했어요", PROMOTION_RECEIVER_VIEW: "경품을 받을 곳을 봤어요", PROMOTION_SENT: "경품을 보냈다고 표시했어요",
  GAME_ON: "미니게임을 켰어요", GAME_OFF: "미니게임을 껐어요", GAME_FOOD_CREATE: "점심 메뉴의 음식을 더했어요", GAME_FOOD_UPDATE: "점심 메뉴의 음식을 고쳤어요", GAME_FOOD_HIDE: "점심 메뉴의 음식을 숨겼어요", GAME_FOOD_RESTORE: "점심 메뉴의 음식을 되돌렸어요", GAME_FOOD_CATEGORY_CREATE: "점심 메뉴의 종류를 더했어요", GAME_FOOD_CATEGORY_UPDATE: "점심 메뉴의 종류를 고쳤어요",
  SHOP_LIST: "학교 주변 가게를 추천 맛집으로 등록했어요", SHOP_REQUEST_CLOSE: "학교 주변 가게의 등록 요청을 내렸어요", SHOP_RELINK: "학교 주변 가게의 카카오 장소를 다시 연결했어요", SHOP_UPDATE: "학교 주변 가게를 고쳤어요", SHOP_HIDE: "학교 주변 가게를 숨겼어요", SHOP_RESTORE: "학교 주변 가게를 다시 보이게 했어요", SHOP_REPORT_HANDLE: "가게 정보의 신고를 처리했어요",
  SHOP_AREA_CREATE: "학교 주변 구역을 더했어요", SHOP_AREA_UPDATE: "학교 주변 구역의 이름을 바꿨어요", SHOP_AREA_HIDE: "학교 주변 구역을 숨겼어요", SHOP_AREA_RESTORE: "학교 주변 구역을 다시 보이게 했어요",
  SHOP_DEAL_CREATE: "제휴를 넣었어요", SHOP_DEAL_UPDATE: "제휴를 고쳤어요", SHOP_DEAL_HIDE: "제휴를 숨겼어요", SHOP_DEAL_RESTORE: "제휴를 되돌렸어요",
  BANNER_CREATE: "배너를 걸었어요", BANNER_TAKE_DOWN: "배너를 내렸어요",
  OFFICIAL_CREATE: "공식 계정을 만들었어요", OFFICIAL_UPDATE: "공식 계정을 고쳤어요", OFFICIAL_STOP: "공식 계정을 멈췄어요", OFFICIAL_RESUME: "공식 계정을 다시 열었어요", OFFICIAL_DELETE: "공식 계정을 지웠어요", OFFICIAL_RESTORE: "지운 공식 계정을 되돌렸어요", OFFICIAL_PURGE: "공식 계정의 글을 완전히 지웠어요", OFFICIAL_REPORT_HANDLE: "공식 계정의 신고를 확인했어요",
  EVENT_CREATE: "크레딧 이벤트를 만들었어요", EVENT_UPDATE: "크레딧 이벤트를 고쳤어요", POPUP_NOTICE_CREATE: "팝업 공지를 만들었어요", POPUP_NOTICE_UPDATE: "팝업 공지를 고쳤어요", SETTING_UPDATE: "설정을 바꿨어요", SETTING_ROLLBACK: "설정을 예전 값으로 되돌렸어요" };

/** 관리 기록의 표. 계정 하나의 기록도 같은 표로 보인다 */
export function ActionTable({ rows }: { rows: AdminAction[] }) {
  return (
    <div className={s.scroll}>
      <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
        <Table.Thead><Table.Tr><Table.Th>시각</Table.Th><Table.Th>관리자</Table.Th><Table.Th>한 일</Table.Th><Table.Th>학번</Table.Th><Table.Th>내용</Table.Th></Table.Tr></Table.Thead>
        <Table.Tbody>
          {rows.map((x) => <Table.Tr key={x.id}><Table.Td>{fullTime(x.createdAt)}</Table.Td><Table.Td>{x.adminName}</Table.Td><Table.Td>{/* 다른 버전의 서버가 남긴 모르는 종류도 올 수 있다 */ TYPE[x.type] ?? SITE_TYPE[x.type] ?? "다른 일을 했어요"}</Table.Td><Table.Td>{x.studentId || (x.type in TYPE ? "탈퇴한 학생" : "–")}</Table.Td><Table.Td className={s.text}>{x.detail || "–"}</Table.Td></Table.Tr>)}
        </Table.Tbody>
      </Table>
    </div>
  );
}
