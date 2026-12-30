"use client";

/* eslint-disable @next/next/no-img-element -- 관리자만 받는 사진이라 next/image를 쓸 수 없다 */
import { Badge, Button, Paper } from "@mantine/core";
import { useParams } from "next/navigation";
import { useCallback, useState, type FormEvent, type ReactNode } from "react";
import { adminShopApi, getAdminShopAreas, type AdminShopDetail, type AdminShopReview, type ShopArea } from "@/lib/api";
import { moodLabel } from "@/lib/shop";
import { AdminLink as Link } from "../../AdminLink";
import { InputModal, type Asked } from "../../accounts/[id]/InputModal";
import { ActionTable } from "../../actions/ActionTable";
import { refreshPending } from "../../AdminNav";
import { useAct } from "../../clubs/useAct";
import { fullTime } from "../../members/format";
import m from "../../members/members.module.css";
import { ReporterLink } from "../../reports/ReporterLink";
import { useLoad } from "../../useLoad";
import { DealTable } from "../DealTable";
import { DISPLAYS, HOME, reasonLabel } from "../labels";
import { LivePlace } from "../LivePlace";
import { RequestTable } from "../RequestTable";
import { ShopFields, toFields } from "../ShopFields";
import { ShopState } from "../Shops";
import s from "../shops.module.css";

const Panel = ({ title, children }: { title: string; children: ReactNode }) => <Paper withBorder component="section" className={m.panel}><h2>{title}</h2>{children}</Paper>;

function Detail({ found, areas, reload }: { found: AdminShopDetail; areas: ShopArea[]; reload: () => Promise<void> }) {
  const { detail, requests, deals, reviews, reports, actions } = found, { shop } = detail, { busy, act } = useAct(), [fields, setFields] = useState(() => toFields(shop)), [asked, setAsked] = useState<Asked | null>(null);
  const change = async (action: () => Promise<unknown>, done: string) => { const ok = await act(action, done); if (ok) { refreshPending(); await reload(); } return ok; };
  const shopReports = reports.filter((it) => !it.reviewId), waiting = shopReports.some((it) => !it.handledAt);
  const hideReview = (it: AdminShopReview) => setAsked({ title: "한 줄 평을 숨길까요?", desc: "다른 학생에게 보이지 않고, 까닭은 쓴 학생에게 보여요. 신고도 처리한 것이 돼요.", label: "까닭", placeholder: "예: 광고예요", action: "숨기기", run: (reason) => change(() => adminShopApi.hideReview(it.id, reason), "한 줄 평을 숨겼어요") });
  return (
    <>
      <Link href={HOME} className={m.back}>가게 목록으로</Link>
      <div className={m.head}>
        <h1><LivePlace shop={shop} /></h1><ShopState it={detail} />
        <div className={m.acts}>
          {detail.hiddenReason || shop.listed ? null : <Button disabled={busy} onClick={() => void change(() => adminShopApi.list(shop.id), "추천 맛집으로 등록했어요")}>추천 맛집으로 등록하기</Button>}
          {detail.hiddenReason ? <Button disabled={busy} onClick={() => void change(() => adminShopApi.hide(shop.id, null), "가게를 다시 보이게 했어요")}>다시 보이기</Button>
            : <Button variant="default" onClick={() => setAsked({ title: "이 가게를 숨길까요?", desc: "목록과 저장한 가게, 추천받는 중에서 바로 사라지고 다시 요청할 수도 없어요. 하고 있는 제휴도 함께 숨기고 올린 단체에 까닭을 알려요. 언제든 되돌릴 수 있어요.", label: "까닭", placeholder: "예: 가게 주인이 내려 달라고 했어요", action: "숨기기", run: (reason) => change(() => adminShopApi.hide(shop.id, reason), "가게를 숨겼어요") })}>숨기기</Button>}
        </div>
      </div>
      {detail.hiddenReason ? <p>숨긴 까닭: {detail.hiddenReason}</p> : null}
      <div className={s.cols}>
        <Panel title="가게 정보">
          <form className={m.form} onSubmit={(e: FormEvent) => { e.preventDefault(); void change(() => adminShopApi.update(shop.id, fields), "가게를 고쳤어요"); }}>
            <ShopFields value={fields} areas={areas} onChange={setFields} />
            <div className={m.confirm}><Button type="submit" loading={busy} >고치기</Button></div>
          </form>
        </Panel>
        <Panel title="상태">
          <dl className={m.facts}>
            <div><dt>넣은 때</dt><dd>{fullTime(detail.createdAt)}</dd></div>
            <div><dt>카카오맵</dt><dd><a href={shop.placeUrl} target="_blank" rel="noopener noreferrer">가게 보기</a></dd></div>
            <div><dt>또 갈래요</dt><dd>{shop.againCount}명</dd></div>
          </dl>
          {shopReports.length ? (
            <>
              <h2 style={{ marginTop: 20 }}>가게 정보 신고</h2>
              <ul className={m.list}>{shopReports.map((it) => <li key={it.id}>{reasonLabel(it)} {it.handledAt ? null : <Badge color="orange">처리 전</Badge>}{it.detail ? <p>{it.detail}</p> : null}<p className={m.meta}><ReporterLink reporter={it.reporter} /> · {fullTime(it.createdAt)}{it.handledAt ? ` · ${it.handledBy} 님이 ${fullTime(it.handledAt)}에 처리했어요` : ""}</p></li>)}</ul>
              {waiting ? <Button variant="default" disabled={busy} onClick={() => void change(() => adminShopApi.handleReports(shop.id), "신고를 처리했어요")}>처리했어요</Button> : null}
            </>
          ) : null}
        </Panel>
      </div>
      <Panel title="등록 요청">{requests.length ? <RequestTable requests={requests} onChange={() => void reload()} /> : <p className={m.empty}>요청한 적이 없어요</p>}</Panel>
      <Panel title="제휴">{deals.length ? <DealTable deals={deals} areas={areas} onChange={() => void reload()} /> : <p className={m.empty}>제휴한 적이 없어요</p>}</Panel>
      <Panel title={`학생들의 한 줄 ${reviews.length}개`}>
        {reviews.length ? (
          <ul className={m.list}>
            {reviews.map((it) => (
              <li key={it.id} data-hidden={it.hiddenReason || it.deletedAt ? "" : undefined}>
                <div className={m.row}>
                  <div>
                    <strong>{it.content}</strong> {it.openReports ? <Badge color="orange">신고 {it.openReports}건</Badge> : null} {it.hiddenReason ? <Badge color="orange">숨겼어요</Badge> : null} {it.deletedAt ? <Badge color="gray">학생이 지웠어요</Badge> : null}
                    <p className={m.meta}><Link href={`/admin/members/${it.writer.memberId}`}>{it.writer.studentId} {it.writer.name}</Link> · {DISPLAYS[it.authorDisplay]} · {fullTime(it.createdAt)}</p>
                    {it.menu || it.moods.length ? <p className={m.meta}>{[it.menu && `추천 메뉴 ${it.menu}`, ...it.moods.map(moodLabel)].filter(Boolean).join(" · ")}</p> : null}
                    {it.hiddenReason ? <p className={m.meta}>숨긴 까닭: {it.hiddenReason}</p> : null}
                    {reports.filter((r) => r.reviewId === it.id).map((r) => <p key={r.id} className={m.meta}>신고: {reasonLabel(r)}{r.detail ? ` (${r.detail})` : ""} · <ReporterLink reporter={r.reporter} />{r.handledAt ? ` · ${r.handledBy} 님이 처리했어요` : ""}</p>)}
                    {it.files.length ? <div className={s.files}>{it.files.map((file) => <a key={file.id} href={adminShopApi.photoUrl(it, file.id)} target="_blank" rel="noopener noreferrer"><img src={adminShopApi.photoUrl(it, file.id)} alt="학생이 올린 사진" loading="lazy" /></a>)}</div> : null}
                  </div>
                  <div className={s.acts}>
                    {it.openReports ? <Button size="compact-md" variant="default" disabled={busy} onClick={() => void change(() => adminShopApi.dismissReview(it.id), "신고를 문제없음으로 뒀어요")}>문제없음</Button> : null}
                    {it.hiddenReason ? <Button size="compact-md" variant="default" disabled={busy} onClick={() => void change(() => adminShopApi.hideReview(it.id, null), "한 줄 평을 되돌렸어요")}>되돌리기</Button> : it.deletedAt ? null : <Button size="compact-md" variant="default" onClick={() => hideReview(it)}>숨기기</Button>}
                  </div>
                </div>
              </li>
            ))}
          </ul>
        ) : <p className={m.empty}>아직 쓴 한 줄이 없어요</p>}
      </Panel>
      <Panel title="관리 기록">{actions.length ? <ActionTable rows={actions} /> : <p className={m.empty}>아직 한 일이 없어요</p>}</Panel>
      {asked ? <InputModal asked={asked} busy={busy} onClose={() => setAsked(null)} /> : null}
    </>
  );
}

/** 가게 하나를 고치고, 제휴와 한 줄 평과 신고를 처리한다 */
export default function AdminShopPage() {
  const { id } = useParams<{ id: string }>(), { data, error, reload } = useLoad(useCallback(() => adminShopApi.get(id), [id])), { data: areas } = useLoad(getAdminShopAreas);
  if (error) return <div role="alert"><p>{error}</p><Button component={Link} href={HOME} variant="default">가게 목록으로</Button></div>;
  if (!data || !areas) return <p role="status">불러오고 있어요</p>;
  return <Detail key={`${data.detail.shop.placeId} ${data.detail.shop.query}`} found={data} areas={areas} reload={reload} />;
}
