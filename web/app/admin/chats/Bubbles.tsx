import { Badge } from "@mantine/core";
import { Attachments } from "@/components/community/Attachments";
import { ReactionIcon } from "@/components/chat/Reactions";
import { Sent } from "@/components/emoticon/Sent";
import { adminChatPhotoUrl, REACTIONS, type AdminChatMessage } from "@/lib/api";
import { chatTime } from "@/lib/chat";
import { seoulDate } from "@/lib/when";
import { AdminLink as Link } from "../AdminLink";
import s from "./conversation.module.css";
import { MOVES } from "./Log";
import { Shared } from "./Shared";

const DAY = new Intl.DateTimeFormat("ko-KR", { dateStyle: "full", timeZone: "Asia/Seoul" });

function noteOf(m: AdminChatMessage) {
  if (m.type === "MESSAGE") return null;
  const who = m.memberId ? `${m.name} 님이 ` : "";
  return m.type === "NOTICE" ? who + m.content : `${who || "탈퇴한 학생이 "}${MOVES[m.type]}`;
}
const senderOf = (m: AdminChatMessage) => m.adminName ?? m.memberId;

function Bubble({ message: m, starts, named }: { message: AdminChatMessage; starts: boolean; named: boolean }) {
  const mine = !!m.adminName;
  return (
    <li className={s.line} data-mine={mine || undefined} data-starts={starts || undefined}>
      {starts && mine ? <p className={s.by}>{m.adminName} 님이 보냄</p> : starts && named ? <p className={s.by}>{m.memberId ? <Link href={`/admin/members/${m.memberId}`}>{m.studentId} {m.name}</Link> : "탈퇴한 학생"}</p> : null}
      <div className={s.words}>
        <div className={s.said}>
          {m.shared ? <Shared shared={m.shared} /> : m.emoticon ? <Sent emoticon={m.emoticon} home="/admin/emoticons" /> : m.content ? <p className={s.bubble}>{m.content}</p> : null}
          <Attachments files={m.files} urlOf={(fileId) => adminChatPhotoUrl(m.id, fileId)} />
        </div>
        <time dateTime={m.createdAt}>{chatTime(m.createdAt)}</time>
      </div>
      {m.hidden ? <Badge color="crimson" size="md">숨긴 메시지</Badge> : null}
      {m.reactions?.length ? <p className={s.reactions}>{m.reactions.map(({ type, count, members }) => <span key={type} title={members.map((it) => it.name).join(", ")}><ReactionIcon type={type} size={16} alt={REACTIONS.find((it) => it.type === type)!.name} />{count}</span>)}</p> : null}
    </li>
  );
}

/** 세종캠퍼스가 한 말은 오른쪽, 학생이 한 말은 왼쪽에 둔다. named면 학생의 이름도 적는다 */
export function Bubbles({ messages, named }: { messages: AdminChatMessage[]; named: boolean }) {
  return (
    <ol className={s.lines} aria-label="전체 대화">
      {messages.map((m, i) => {
        const before = messages[i - 1], isNewDay = !before || seoulDate(before.createdAt) !== seoulDate(m.createdAt), note = noteOf(m);
        return [
          isNewDay ? <li key={`day-${m.id}`} className={s.note}>{DAY.format(new Date(m.createdAt))}</li> : null,
          note ? <li key={m.id} className={s.note}>{note}</li> : <Bubble key={m.id} message={m} named={named} starts={isNewDay || before.type !== "MESSAGE" || senderOf(before) !== senderOf(m)} />,
        ];
      })}
    </ol>
  );
}
