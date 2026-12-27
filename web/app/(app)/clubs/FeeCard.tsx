import { Button } from "@/components/Button";
import type { ClubEventFee } from "@/lib/api";
import { won } from "@/lib/eventForm";
import { toast, toastError } from "@/lib/toast";
import { whenLabel } from "@/lib/when";
import s from "./clubs.module.css";

/** 보낼 참가비와 계좌 */
export function FeeCard({ fee: { amount, bank, accountHolder, accountNumber, until } }: { fee: ClubEventFee }) {
  const copy = () => navigator.clipboard.writeText(accountNumber).then(() => toast("계좌번호를 복사했어요"), () => toastError("계좌번호를 복사하지 못했어요. 길게 눌러 복사해 주세요."));
  return (
    <div className={s.fee}>
      <p>{whenLabel(until)}까지 보내 주세요</p>
      <strong>{won(amount)}</strong>
      <div><p>{bank} · {accountHolder}<br /><b>{accountNumber}</b></p><Button aria-label="계좌번호 복사하기" onClick={() => void copy()}>복사하기</Button></div>
    </div>
  );
}

/** 캡처를 누가 보고 언제까지 보관하는지. 캡처를 받지 않으면 참가비 기록만 알린다 */
export const FeeNotice = ({ clubName, receipt }: { clubName: string; receipt: boolean }) => (
  <>
    <ul className={s.keep}>
      {receipt ? <><li>{clubName} 운영진이 보고, 다른 부원에게는 보이지 않아요.</li><li>회계에 쓰려고 행사가 끝나도 보관해요.</li><li>탈퇴하면 캡처는 지우고 이름, 금액, 냈는지는 남겨요.</li></> : <li>탈퇴해도 회계에 쓰려고 이름, 금액, 냈는지는 남겨요.</li>}
    </ul>
    {receipt ? <p className={s.note} style={{ marginTop: 8 }}>남은 돈이 보이면 가리고 올려도 돼요.</p> : null}
  </>
);
