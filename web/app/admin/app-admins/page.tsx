"use client";

import { Badge, Button, Modal, NativeSelect, Paper, Table, TextInput } from "@mantine/core";
import { useState, type FormEvent } from "react";
import { PERMISSION_GROUPS, type AdminPermission } from "@/lib/adminPermissions";
import { addAppAdmin, findAppAdminCandidate, getAppAdmins, putAdminOwner, putAdminPermissions, removeAppAdmin, type AppAdmin, type AppAdminCandidate } from "@/lib/api";
import { toast, toastError } from "@/lib/toast";
import { useAdmin } from "../adminMe";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { useFail, useLoad } from "../useLoad";
import { CopyModal } from "./CopyModal";
import { PermissionFields } from "./PermissionFields";
import p from "./permissions.module.css";

const CLOSE = { "aria-label": "닫기" };

/** 켜 둔 권한을 묶음마다 세고 앞의 세 가지만 적는다 */
function Allowed({ admin }: { admin: AppAdmin }) {
  if (admin.owner) return <><Badge color="crimson" variant="light">최고 관리자</Badge> <span className={s.meta}>모든 일을 할 수 있어요</span></>;
  const labels = PERMISSION_GROUPS.flatMap((g) => g.items.filter((it) => admin.permissions.includes(it.key)).map((it) => it.label));
  if (!labels.length) return <span className={s.meta}>권한을 켜면 일을 맡길 수 있어요</span>;
  return (
    <>
      {PERMISSION_GROUPS.map(({ group, items }) => {
        const on = items.filter((it) => admin.permissions.includes(it.key)).length;
        return on ? <Badge key={group} color="gray" variant="light" mr={4}>{group} {on === items.length ? "모두" : `${on}개`}</Badge> : null;
      })}
      <p className={s.meta}>{labels.slice(0, 3).join(", ")}{labels.length > 3 ? ` 외 ${labels.length - 3}개` : ""}</p>
    </>
  );
}

/** 최고 관리자가 다른 관리자를 등록하고 권한을 정한다 */
export default function AppAdminsPage() {
  const { emergency } = useAdmin(), fail = useFail(), { data, error, reload } = useLoad(getAppAdmins);
  const [busy, setBusy] = useState(false);
  const [adding, setAdding] = useState(false), [studentId, setStudentId] = useState("");
  const [found, setFound] = useState<AppAdminCandidate | null>(null), [invalid, setInvalid] = useState("");
  const [removing, setRemoving] = useState<AppAdmin | null>(null), [promoting, setPromoting] = useState<AppAdmin | null>(null);
  const [editing, setEditing] = useState<AppAdmin | null>(null), [permissions, setPermissions] = useState<AdminPermission[]>([]);
  const [copying, setCopying] = useState<AppAdmin | null>(null), [likeId, setLikeId] = useState("");
  const owner = data?.find((it) => it.owner), others = data?.filter((it) => !it.owner) ?? [], sources = others.filter((it) => it.permissions.length);

  /** 등록할 때 이미 있는 관리자의 권한으로 채운다. 고르지 않음으로 돌리면 모두 끈다 */
  function fillLike(memberId: string) {
    setLikeId(memberId);
    setPermissions(sources.find((it) => it.memberId === memberId)?.permissions ?? []);
  }
  function type(next: string) {
    setStudentId(next);
    setFound(null);
    setInvalid("");
  }
  async function act(action: () => Promise<unknown>, onError: (message: string) => void) {
    setBusy(true);
    try {
      await action();
    } catch (err) {
      const message = fail(err, "지금은 처리하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) onError(message);
    } finally {
      setBusy(false);
    }
  }
  function submit(e: FormEvent) {
    e.preventDefault();
    void act(async () => {
      if (!found) { setFound(await findAppAdminCandidate(studentId)); return; }
      await addAppAdmin(found.memberId, permissions);
      setAdding(false);
      toast("관리자로 등록했어요");
      void reload();
    }, setInvalid);
  }
  const save = (it: AppAdmin) => act(async () => {
    await putAdminPermissions(it.memberId, permissions);
    setEditing(null);
    toast("권한을 바꿨어요");
    void reload();
  }, toastError);
  const copy = (from: AppAdmin, targets: AppAdmin[]) => act(async () => {
    try {
      for (const it of targets) await putAdminPermissions(it.memberId, from.permissions);
      setCopying(null);
      toast(`${targets.length}명에게 권한을 복사했어요`);
    } finally {
      // 도중에 실패해도 이미 바뀐 관리자가 보이게 한다
      void reload();
    }
  }, toastError);
  const promote = (it: AppAdmin) => act(async () => {
    await putAdminOwner(it.memberId);
    setPromoting(null);
    toast("최고 관리자로 정했어요");
    void reload();
  }, toastError);
  const remove = (it: AppAdmin) => act(async () => {
    await removeAppAdmin(it.memberId);
    setRemoving(null);
    toast("관리자에서 뺐어요");
    void reload();
  }, toastError);

  return (
    <>
      <p className={s.meta} style={{ maxWidth: 720 }}>등록한 학생은 학번과 학교 포털 비밀번호로 웹과 앱의 관리 화면에 들어와요. 켜 둔 일만 할 수 있어요. 알림을 받을 사람은 관리자 알림에서 따로 정해요.</p>
      <div className={s.buttons} style={{ marginBottom: 16 }}><Button onClick={() => { type(""); fillLike(""); setAdding(true); }}>관리자 등록하기</Button></div>
      {error ? <p role="alert">{error}</p> : !data ? <p role="status">불러오고 있어요</p> : !data.length ? <p className={s.empty}>일을 함께할 관리자를 등록해 보세요</p> : (
        <div className={s.scroll}>
          <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
            <Table.Thead><Table.Tr><Table.Th>관리자</Table.Th><Table.Th>할 수 있는 일</Table.Th><Table.Th>등록한 때</Table.Th><Table.Th>앱에서 마지막으로 연 때</Table.Th><Table.Th>관리</Table.Th></Table.Tr></Table.Thead>
            <Table.Tbody>
              {data.map((it) => (
                <Table.Tr key={it.memberId}>
                  <Table.Td><strong>{it.name}</strong><p className={s.meta}>{[it.studentId, it.major].filter(Boolean).join(" · ")}</p></Table.Td>
                  <Table.Td className={s.text}><Allowed admin={it} /></Table.Td>
                  <Table.Td>{fullTime(it.registeredAt)}<p className={s.meta}>{it.registeredBy} 님이 등록했어요</p></Table.Td>
                  <Table.Td>{it.lastOpenedAt ? fullTime(it.lastOpenedAt) : "아직 열지 않았어요"}</Table.Td>
                  <Table.Td>
                    {it.owner ? null : (
                      <>
                        {emergency ? <Button size="compact-md" variant="default" mr={8} disabled={busy} onClick={() => setPromoting(it)}>최고 관리자로 정하기</Button> : null}
                        <Button size="compact-md" variant="default" mr={8} disabled={busy} onClick={() => { setPermissions(it.permissions); setEditing(it); }}>권한 바꾸기</Button>
                        {it.permissions.length && others.length > 1 ? <Button size="compact-md" variant="default" mr={8} disabled={busy} onClick={() => setCopying(it)}>권한 복사하기</Button> : null}
                        <Button size="compact-md" variant="default" disabled={busy} onClick={() => setRemoving(it)}>빼기</Button>
                      </>
                    )}
                  </Table.Td>
                </Table.Tr>
              ))}
            </Table.Tbody>
          </Table>
        </div>
      )}
      <Modal opened={adding} onClose={() => setAdding(false)} title="관리자 등록하기" size="lg" centered closeButtonProps={CLOSE}>
        <form className={s.form} onSubmit={submit}>
          <TextInput label="학번" inputMode="numeric" autoComplete="off" maxLength={20} data-autofocus value={studentId} error={invalid} onChange={(e) => type(e.currentTarget.value)} />
          {found ? <Paper role="status" bg="var(--seed-color-bg-neutral-weak)" px={16} py={14}><strong>{found.name}</strong><p className={s.meta}>{[found.major, "이 학생이 맞으면 권한을 골라 주세요"].filter(Boolean).join(" · ")}</p></Paper> : null}
          {found && sources.length ? <NativeSelect label="다른 관리자와 똑같이 맞추기" description="고르면 권한이 채워져요. 이어서 고칠 수 있어요" value={likeId} onChange={(e) => fillLike(e.currentTarget.value)} data={[{ value: "", label: "직접 고르기" }, ...sources.map((it) => ({ value: it.memberId, label: `${it.name} · 권한 ${it.permissions.length}개` }))]} /> : null}
          {found ? <div><PermissionFields value={permissions} onChange={setPermissions} /></div> : null}
          <div className={p.foot}><Button variant="default" onClick={() => setAdding(false)}>닫기</Button><Button type="submit" loading={busy} disabled={!studentId.trim()}>{found ? "등록하기" : "학생 찾기"}</Button></div>
        </form>
      </Modal>
      <Modal opened={!!editing} onClose={() => setEditing(null)} title={`${editing?.name ?? ""} 님이 할 수 있는 일`} size="lg" centered closeButtonProps={CLOSE}>
        <span className={s.meta}>저장하면 웹과 앱에 바로 적용돼요</span>
        <PermissionFields key={editing?.memberId} value={permissions} onChange={setPermissions} />
        <div className={p.foot}><Button variant="default" onClick={() => setEditing(null)}>닫기</Button><Button loading={busy} onClick={() => { if (editing) void save(editing); }}>저장하기</Button></div>
      </Modal>
      {copying ? <CopyModal from={copying} others={others.filter((it) => it.memberId !== copying.memberId)} busy={busy} onCopy={(targets) => void copy(copying, targets)} onClose={() => setCopying(null)} /> : null}
      <Modal opened={!!promoting} onClose={() => setPromoting(null)} title={`${promoting?.name ?? ""} 님을 최고 관리자로 정할까요?`} centered closeButtonProps={CLOSE}>
        <div className={s.form}>
          <span>최고 관리자는 한 명이에요. 모든 일을 할 수 있고 다른 관리자의 권한을 정해요.{owner ? ` ${owner.name} 님은 일반 관리자로 바뀌어요.` : ""}</span>
          <div className={s.confirm}><Button variant="default" onClick={() => setPromoting(null)}>닫기</Button><Button loading={busy} onClick={() => { if (promoting) void promote(promoting); }}>최고 관리자로 정하기</Button></div>
        </div>
      </Modal>
      <Modal opened={!!removing} onClose={() => setRemoving(null)} title={`${removing?.name ?? ""} 님을 관리자에서 뺄까요?`} centered closeButtonProps={CLOSE}>
        <div className={s.form}>
          <span>바로 웹과 앱의 관리 화면을 쓸 수 없어요. 학생으로는 그대로 쓸 수 있고, 언제든 다시 등록할 수 있어요.</span>
          <div className={s.confirm}><Button variant="default" onClick={() => setRemoving(null)}>닫기</Button><Button loading={busy} onClick={() => { if (removing) void remove(removing); }}>빼기</Button></div>
        </div>
      </Modal>
    </>
  );
}
