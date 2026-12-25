import { Badge, Button, Checkbox, NativeSelect, Paper, Table, Textarea, TextInput } from "@mantine/core";
import { useCallback, useState, type FormEvent } from "react";
import { Dialog } from "@/components/Dialog";
import { getAdminMemberPush, getSentNotifications, sendTestPush, type DeviceDelivery, type MemberPushInfo, type NotificationSample } from "@/lib/api";
import { toast, toastError } from "@/lib/toast";
import { useFail, useLoad } from "../../useLoad";
import { fullTime } from "../format";
import s from "../members.module.css";
import { PagedList } from "../PagedList";
import { Facts } from "./Facts";

const PLATFORM = { IOS: "iOS", ANDROID: "Android" };
const OUTCOME = { SENT: "보냈어요", EXPIRED: "앱을 지운 기기라 목록에서 뺐어요", FAILED: "보내지 못했어요" };
const STATUS: Record<string, string> = { SENT: "보냈어요", NO_DEVICE: "기기가 없어 알림함에만", FAILED: "실패했어요", PENDING: "보내는 중", UNKNOWN: "기록이 없어요" };

type Result = { label: string; error?: string; deliveries: DeviceDelivery[] };

/** 한 학생의 기기와 알림 설정을 보고, 고른 기기에 종류별 테스트 푸시를 보낸다 */
export function MemberPush({ memberId }: { memberId: string }) {
  const { data, error, reload } = useLoad(useCallback(() => getAdminMemberPush(memberId), [memberId]));
  // 보낼 때마다 올려 기록을 첫 쪽부터 다시 읽는다
  const [sentCount, setSentCount] = useState(0);
  const loadSent = useCallback((page: number) => getSentNotifications(memberId, page), [memberId]);
  if (error) return <div role="alert"><p>{error}</p><Button variant="default" onClick={() => void reload()}>다시 시도하기</Button></div>;
  if (!data) return <p role="status">불러오고 있어요</p>;
  const { settings, samples } = data;
  return (
    <>
      <PushTest memberId={memberId} info={data} onSent={() => { setSentCount((n) => n + 1); void reload(); }} />
      <Paper withBorder component="section" className={s.panel}>
        <h2>알림 설정</h2>
        {settings.enabled ? null : <p>학생이 모든 알림을 꺼 뒀어요</p>}
        <Facts items={[
          ...settings.domains.map((d): [string, string] => [d.label, d.enabled ? d.kinds.filter((k) => k.enabled).map((k) => k.label).join(", ") || "켠 종류가 없어요" : "꺼 뒀어요"]),
          ["키워드", settings.keywords.join(", ")],
          ["소리 없이 받는 시간", settings.quiet.enabled ? `${settings.quiet.start}~${settings.quiet.end}` : "꺼 뒀어요"],
        ]} />
      </Paper>
      <Paper withBorder component="section" className={s.panel}>
        <h2>보낸 알림</h2>
        <PagedList key={sentCount} load={loadSent} unit="건" empty="알림을 보내면 여기에 모여요">
          {(rows) => (
            <div className={s.scroll}>
              <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg">
                <Table.Thead><Table.Tr>{["보낸 때", "알림", "내용", "열 화면", "결과", "읽음"].map((x) => <Table.Th key={x}>{x}</Table.Th>)}</Table.Tr></Table.Thead>
                <Table.Tbody>
                  {rows.map((n) => (
                    <Table.Tr key={n.id}>
                      <Table.Td>{fullTime(n.createdAt)}</Table.Td>
                      <Table.Td>{samples.find((x) => x.domain === n.domain)?.domainLabel ?? n.domain} {n.test ? <Badge color="gray">테스트</Badge> : null}</Table.Td>
                      <Table.Td className={s.text}><strong>{n.title}</strong><p className={s.meta}>{n.body}</p></Table.Td>
                      <Table.Td className={s.text}>{n.path ?? "알림 상세"}</Table.Td>
                      <Table.Td>{STATUS[n.pushStatus] ?? n.pushStatus}{n.delivered ? ` · ${n.delivered}대` : ""}</Table.Td>
                      <Table.Td>{n.read ? "읽었어요" : "–"}</Table.Td>
                    </Table.Tr>
                  ))}
                </Table.Tbody>
              </Table>
            </div>
          )}
        </PagedList>
      </Paper>
    </>
  );
}

function PushTest({ memberId, info: { devices, settings, samples }, onSent }: { memberId: string; info: MemberPushInfo; onSent: () => void }) {
  const fail = useFail();
  const [skipped, setSkipped] = useState<string[]>([]);
  const [draft, setDraft] = useState<NotificationSample>(samples[0]);
  const [confirm, setConfirm] = useState(false);
  const [progress, setProgress] = useState<number | null>(null);
  const [results, setResults] = useState<Result[]>([]);
  // 보낸 뒤 사라진 기기도 결과에 이름이 보이게 한다
  const [names, setNames] = useState<Record<string, string>>({});
  const chosen = devices.filter((d) => !skipped.includes(d.id));
  const busy = progress !== null;
  const domains = [...new Set(samples.map((x) => x.domain))];
  const isOff = (x: NotificationSample) => {
    const domain = settings.domains.find((d) => d.code === x.domain), kind = domain?.kinds.find((k) => k.code === x.code);
    return !!kind && !(settings.enabled && domain?.enabled && kind.enabled);
  };
  const edit = (change: Partial<NotificationSample>) => setDraft((now) => ({ ...now, ...change }));

  async function send(targets: NotificationSample[]) {
    const deviceIds = chosen.map((d) => d.id);
    setConfirm(false);
    setNames(Object.fromEntries(devices.map((d, i) => [d.id, `${i + 1}. ${PLATFORM[d.platform]}`])));
    setResults([]);
    let failed = 0;
    for (const [i, { label, domain, title, body, path }] of targets.entries()) {
      setProgress(i + 1);
      try {
        const deliveries = await sendTestPush(memberId, { domain, title, body, path: path?.trim() || null, deviceIds });
        if (!deliveries.some((d) => d.outcome === "SENT")) failed++;
        setResults((now) => [...now, { label, deliveries }]);
      } catch (err) {
        const message = fail(err, "지금은 보내지 못했어요. 잠시 뒤 다시 시도해 주세요.");
        if (!message) return; // 로그인 화면으로 간다
        failed++;
        setResults((now) => [...now, { label, error: message, deliveries: [] }]);
      }
    }
    setProgress(null);
    if (failed) toastError(`${targets.length}개 가운데 ${failed}개를 보내지 못했어요`);
    else toast(`테스트 푸시 ${targets.length}개를 보냈어요`);
    onSent();
  }
  const submit = (e: FormEvent) => { e.preventDefault(); void send([draft]); };

  return (
    <>
      <Paper withBorder component="section" className={s.panel}>
        <h2>등록된 기기 {devices.length}대</h2>
        {devices.length ? (
          <ul className={s.list}>
            {devices.map((d, i) => (
              <li key={d.id}>
                <Checkbox label={`${i + 1}. ${PLATFORM[d.platform]}`} description={`마지막으로 앱을 켠 때 ${fullTime(d.updatedAt)} · 처음 등록한 때 ${fullTime(d.createdAt)}`} disabled={busy}
                  checked={!skipped.includes(d.id)} onChange={(e) => { const on = e.currentTarget.checked; setSkipped((now) => (on ? now.filter((x) => x !== d.id) : [...now, d.id])); }} />
              </li>
            ))}
          </ul>
        ) : <p className={s.empty}>학생이 앱에서 로그인하면 여기에 보여요</p>}
      </Paper>
      <Paper withBorder component="section" className={s.panel}>
        <h2>테스트 푸시</h2>
        <form className={s.form} onSubmit={submit}>
          <NativeSelect label="알림 종류" value={draft.code} disabled={busy} onChange={(e) => { const code = e.currentTarget.value; setDraft(samples.find((x) => x.code === code)!); }}
            description={isOff(draft) ? "학생이 꺼 둔 알림이에요. 테스트는 그래도 보내요." : undefined}
            data={domains.map((domain) => {
              const items = samples.filter((x) => x.domain === domain);
              return { group: items[0].domainLabel, items: items.map((x) => ({ value: x.code, label: isOff(x) ? `${x.label} (꺼 둠)` : x.label })) };
            })} />
          <TextInput label="제목" value={draft.title} maxLength={100} disabled={busy} onChange={(e) => edit({ title: e.currentTarget.value })} />
          <Textarea label="내용" value={draft.body} maxLength={200} autosize minRows={2} disabled={busy} onChange={(e) => edit({ body: e.currentTarget.value })} />
          <TextInput label="눌렀을 때 열 화면" placeholder="비워 두면 알림 상세를 열어요" value={draft.path ?? ""} maxLength={200} disabled={busy} onChange={(e) => edit({ path: e.currentTarget.value })}
            description={draft.path?.includes("{attendUntil}") ? "{attendUntil}은 보낼 때부터 15분 뒤로 바꿔요. 그동안 누르면 세종대 앱까지 열려요." : undefined} />
          <div className={s.confirm}>
            <Button variant="default" disabled={busy || !chosen.length} onClick={() => setConfirm(true)}>모든 종류 보내기</Button>
            <Button type="submit" loading={busy} disabled={!chosen.length || !draft.title.trim() || !draft.body.trim()}>{chosen.length}대에 보내기</Button>
          </div>
        </form>
        <div role="status">
          {busy ? <p>{progress}번째 알림을 보내고 있어요</p> : null}
          {results.length ? (
            <>
              <ul className={s.list}>
                {results.map((r, i) => (
                  <li key={i}><strong>{r.label}</strong>
                    <p className={s.meta}>{r.error ?? (r.deliveries.map((d) => `${names[d.deviceId]} ${OUTCOME[d.outcome]}`).join(" · ") || "받을 기기가 사라졌어요")}</p></li>
                ))}
              </ul>
              <p className={s.meta}>보냈는데 휴대폰에 보이지 않으면 휴대폰 설정에서 앱 알림을 켰는지 확인해 주세요.</p>
            </>
          ) : null}
        </div>
      </Paper>
      <Dialog open={confirm} onClose={() => setConfirm(false)} title={`테스트 푸시 ${samples.length}개를 보낼까요?`}
        actions={<><Button variant="default" onClick={() => setConfirm(false)}>닫기</Button><Button onClick={() => void send(samples)}>{samples.length}개 보내기</Button></>}>
        고른 기기 {chosen.length}대에 종류마다 하나씩 보내고, 학생의 알림함에도 남아요.
      </Dialog>
    </>
  );
}
