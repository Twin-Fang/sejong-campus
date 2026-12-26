"use client";

import Link from "next/link";
import { Avatar } from "@/components/Avatar";
import { Button } from "@/components/Button";
import { Icon } from "@/components/Icon";
import { Skeleton } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import { AuthorFace } from "@/components/official/Author";
import { getStories } from "@/lib/api";
import { settleStories, useChanges, useFresh } from "@/lib/feed";
import { retryUpload, stopUpload, uploadAsMe, useUpload } from "@/lib/feedUpload";
import { useMe } from "@/lib/me";
import { authorLabel } from "@/lib/official";
import s from "./feed.module.css";

export const NEW_STORY = "/community/upload?to=story";
const load = () => getStories().then((groups) => { settleStories(groups); return groups; });

/** 올리는 중이거나 올리지 못한 사진 */
export function UploadCard() {
  const upload = useUpload();
  // 스토리를 올리는 동안에는 내 스토리의 줄이 차오른다
  if (!upload || (upload.to === "story" && !upload.failed)) return null;
  const { failed, blobs, ids, preview, account, lost } = upload;
  return (
    <div className={s.uploading} role="status">
      {/* eslint-disable-next-line @next/next/no-img-element -- 아직 올리지 않은 사진이다 */}
      <img src={preview} alt="" width={48} height={48} />
      <div>
        <b>{failed ? (lost ? `${account!.name} 이름으로 올릴 수 없어요` : "사진을 올리지 못했어요") : `사진 ${blobs.length}장을 올리고 있어요`}</b>
        {failed ? <><p>{failed} 사진과 글은 그대로 있어요.</p><div className={s.again}>{lost ? <Button variant="danger" onClick={uploadAsMe}>내 이름으로 올리기</Button> : <Button variant="danger" onClick={retryUpload}>다시 올리기</Button>}<Button onClick={stopUpload}>그만두기</Button></div></>
          : <progress value={ids.length + 0.5} max={blobs.length + 1} aria-label="올린 정도" />}
      </div>
    </div>
  );
}

/** 맨 위의 스토리 줄. 내 것, 아직 안 본 것, 본 것의 차례다 */
export function Stories() {
  const me = useMe(), upload = useUpload(), { liveStories } = useChanges(), { value, error, retry } = useFresh(load);
  const groups = liveStories(value ?? []), mine = groups.find((it) => it.mine && !it.author.official), sending = upload?.to === "story" && !upload.account && !upload.failed;
  const open = (e: React.MouseEvent<HTMLAnchorElement>) => e.currentTarget.focus({ preventScroll: true }); // Safari는 누른 링크에 초점을 주지 않아 닫은 뒤 돌아올 자리를 모른다
  return (
    <section className={s.strip} data-strip aria-label="스토리">
      {error ? <SectionFailed className={s.stripFailed} message={`스토리를 불러오지 못했어요. ${error}`} onRetry={retry} /> : (
        <ul>
          <li>
            <Link href={mine ? `/community/stories/${me.id}` : NEW_STORY} scroll={false} onClick={open} aria-label={mine ? "내 스토리 보기" : "내 스토리 올리기"}>
              <span className={s.ring} data-mine={mine ? undefined : ""} data-seen="" data-sending={sending || undefined}><Avatar code={me.avatar} size={40} />{mine || sending ? null : <i><Icon name="plus" size={14} /></i>}</span>내 스토리
            </Link>
          </li>
          {!value ? [0, 1, 2, 3].map((i) => <li key={i} inert><span><span className={s.ring}><Skeleton w="58px" h="58px" radius="full" /></span><Skeleton w="3em" /></span></li>) : null}
          {groups.filter((it) => it !== mine).map(({ author, seen }) => (
            <li key={author.memberId}>
              <Link href={`/community/stories/${author.memberId}`} scroll={false} onClick={open} aria-label={`${authorLabel(author)}의 ${seen ? "본" : "새"} 스토리`} data-seen={seen ? "" : undefined}>
                <span className={s.ring} data-seen={seen ? "" : undefined} data-official={author.official ? "" : undefined}><AuthorFace author={author} size={author.official ? 58 : 40} /></span><span className={s.who}>{author.name}</span>
              </Link>
            </li>
          ))}
        </ul>
      )}
      <UploadCard />
    </section>
  );
}
