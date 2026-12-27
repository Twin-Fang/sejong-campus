"use client";

import { Badge, Button, Group, Modal, Paper, SegmentedControl, Table, TextInput } from "@mantine/core";
import { useState } from "react";
import { FoodArt, LID_COLORS } from "@/components/game/FoodArt";
import { getAdminFoods, getGameActions, saveFoodCategory, setFoodHidden, type AdminFood, type FoodCategory } from "@/lib/api";
import { useAct } from "../clubs/useAct";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { useLoad } from "../useLoad";
import { Actions } from "./Actions";
import { BulkForm, FoodForm } from "./FoodForms";
import f from "./foods.module.css";

const PAGE = 20;

/** 점심 메뉴 추천의 음식과 종류. 바꾸면 학생 화면에 바로 보인다 */
export function Foods() {
  const { data, error, reload } = useLoad(getAdminFoods), actions = useLoad(getGameActions), { act, busy } = useAct();
  const [query, setQuery] = useState(""), [shown, setShown] = useState("all"), [kind, setKind] = useState<string | null>(null), [limit, setLimit] = useState(PAGE);
  const [editing, setEditing] = useState<AdminFood | "new" | "bulk" | null>(null), [naming, setNaming] = useState<FoodCategory | "new" | null>(null), [name, setName] = useState("");
  const refresh = () => Promise.all([reload(), actions.reload()]);
  if (error) return <div role="alert"><p>{error}</p><Button variant="default" onClick={() => void reload()}>다시 시도하기</Button></div>;
  if (!data) return <p role="status">불러오고 있어요</p>;
  const { categories, foods } = data, hidden = foods.filter((it) => it.hidden).length, kindOf = (id: string) => categories.find((it) => it.id === id)!;
  const found = foods.filter((it) => (!kind || it.categoryId === kind) && (shown === "all" || it.hidden === (shown === "hidden")) && it.name.includes(query.trim()));
  const done = () => { setEditing(null); void refresh(); };
  const countOf = (id: string) => foods.filter((it) => it.categoryId === id).length;
  async function saveKind(e: React.FormEvent) {
    e.preventDefault();
    if (await act(() => saveFoodCategory(naming === "new" ? null : (naming as FoodCategory).id, name), naming === "new" ? "종류를 더했어요" : "고쳤어요")) { setNaming(null); await refresh(); }
  }
  return (
    <>
      <div className={f.layout}>
        <div>
          <div className={f.tools}>
            <TextInput type="search" aria-label="음식 이름으로 찾기" placeholder="음식 이름으로 찾기" value={query} onChange={(e) => { setQuery(e.currentTarget.value); setLimit(PAGE); }} />
            <Button variant="default" onClick={() => setEditing("bulk")}>한꺼번에 넣기</Button><Button onClick={() => setEditing("new")}>음식 더하기</Button>
          </div>
          <Paper withBorder component="section" className={s.panel} aria-label="음식">
            <SegmentedControl aria-label="볼 음식" mb="sm" value={shown} onChange={(next) => { setShown(next); setLimit(PAGE); }} data={[{ value: "all", label: `전체 ${foods.length}` }, { value: "visible", label: `보이는 음식 ${foods.length - hidden}` }, { value: "hidden", label: `숨긴 음식 ${hidden}` }]} />
            {found.length ? (
              <div className={s.scroll}>
                <Table className={s.table} style={{ minWidth: 640 }} verticalSpacing="xs">
                  <Table.Thead><Table.Tr>{["음식", "종류", "상태", "고친 때"].map((it) => <Table.Th key={it}>{it}</Table.Th>)}<Table.Th aria-label="할 일" /></Table.Tr></Table.Thead>
                  <Table.Tbody>
                    {found.slice(0, limit).map((it) => (
                      <Table.Tr key={it.id}>
                        <Table.Td><span className={f.name}><span className={f.thumb}><FoodArt food={{ ...it, tone: kindOf(it.categoryId).tone }} /></span>{it.name}</span></Table.Td><Table.Td>{kindOf(it.categoryId).name}</Table.Td>
                        <Table.Td><Badge color={it.hidden ? "orange" : "green"}>{it.hidden ? "숨겼어요" : "보여요"}</Badge></Table.Td><Table.Td>{fullTime(it.updatedAt)}</Table.Td>
                        <Table.Td><Group gap="xs" justify="end" wrap="nowrap">
                          <Button size="xs" variant="default" aria-label={`${it.name} 고치기`} onClick={() => setEditing(it)}>고치기</Button>
                          <Button size="xs" variant="default" disabled={busy} aria-label={`${it.name} ${it.hidden ? "되돌리기" : "숨기기"}`} onClick={() => void act(() => setFoodHidden(it.id, !it.hidden), it.hidden ? "음식을 되돌렸어요" : "음식을 숨겼어요. 학생 화면에서 바로 빠져요").then(refresh)}>{it.hidden ? "되돌리기" : "숨기기"}</Button>
                        </Group></Table.Td>
                      </Table.Tr>
                    ))}
                  </Table.Tbody>
                </Table>
              </div>
            ) : <p className={s.empty}>맞는 음식을 찾지 못했어요</p>}
            {found.length > limit ? <div className={s.pager}><Button variant="default" onClick={() => setLimit(limit + PAGE)}>{Math.min(PAGE, found.length - limit)}개 더 보기</Button></div> : null}
          </Paper>
        </div>
        <Paper withBorder component="section" className={s.panel} style={{ marginTop: 0 }}>
          <h2>종류</h2>
          <ul className={f.kinds}>
            <li><button type="button" aria-pressed={!kind} onClick={() => setKind(null)}><span>전체</span><b>{foods.length}</b></button></li>
            {categories.map((it) => (
              <li key={it.id}>
                <button type="button" aria-pressed={kind === it.id} onClick={() => { setKind(it.id); setLimit(PAGE); }}><i style={{ background: LID_COLORS[it.tone % LID_COLORS.length] }} /><span>{it.name}</span><b>{countOf(it.id)}</b></button>
                <Button size="xs" variant="subtle" color="gray" aria-label={`${it.name} 종류 고치기`} onClick={() => { setName(it.name); setNaming(it); }}>고치기</Button>
              </li>
            ))}
          </ul>
          <Button variant="default" onClick={() => { setName(""); setNaming("new"); }}>종류 더하기</Button>
        </Paper>
      </div>
      <Actions {...actions} />
      {editing === "bulk" ? <BulkForm categories={categories} foods={foods} onDone={done} onClose={() => setEditing(null)} />
        : editing ? <FoodForm food={editing === "new" ? null : editing} categories={categories} first={kind ?? categories[0].id} onDone={done} onClose={() => setEditing(null)} /> : null}
      <Modal opened={naming !== null} onClose={() => setNaming(null)} title={naming === "new" ? "종류를 더할까요?" : "종류를 고칠까요?"} centered closeButtonProps={{ "aria-label": "닫기" }}>
        <form className={s.form} onSubmit={(e) => void saveKind(e)}>
          <TextInput label="이름" required maxLength={8} placeholder="예: 채식" value={name} onChange={(e) => setName(e.currentTarget.value)} inputWrapperOrder={["label", "input", "description", "error"]}
            description={naming === "new" ? "음식을 넣으면 학생 화면에 보여요" : naming ? `${naming.name} 음식 ${countOf(naming.id)}개에 함께 바뀌어요` : ""} />
          <div className={s.confirm}><Button variant="default" onClick={() => setNaming(null)}>닫기</Button><Button type="submit" loading={busy} disabled={!name.trim()}>{naming === "new" ? "더하기" : "고치기"}</Button></div>
        </form>
      </Modal>
    </>
  );
}
