"use client";

import { Button, Group, Modal, Textarea, TextInput } from "@mantine/core";
import { useEffect, useState } from "react";
import { Chip } from "@/components/Chip";
import { FoodArt } from "@/components/game/FoodArt";
import { createFoods, saveFood, type AdminFood, type FoodCategory } from "@/lib/api";
import { ITEM_LENGTH } from "@/lib/game";
import { useAct } from "../clubs/useAct";
import s from "../members/members.module.css";
import { FilePick } from "../promotions/[id]/FilePick";
import f from "./foods.module.css";

function KindPick({ label, categories, value, onChange }: { label: string; categories: FoodCategory[]; value: string; onChange: (id: string) => void }) {
  return <div><p id="food-kind">{label}</p><Group gap={6} role="group" aria-labelledby="food-kind">{categories.map((it) => <Chip key={it.id} selected={it.id === value} onClick={() => onChange(it.id)}>{it.name}</Chip>)}</Group></div>;
}

/** 음식 하나를 더하거나 고친다. 그림은 없어도 된다 */
export function FoodForm({ food, categories, first, onDone, onClose }: { food: AdminFood | null; categories: FoodCategory[]; /** 처음에 골라 둘 종류 */ first: string; onDone: () => void; onClose: () => void }) {
  const [name, setName] = useState(food?.name ?? ""), [categoryId, setCategoryId] = useState(food?.categoryId ?? first), [image, setImage] = useState<{ file: File; url: string } | null>(null), [removeImage, setRemoveImage] = useState(false), { act, busy } = useAct();
  // 고른 그림의 미리 보기 주소는 다 쓰면 돌려준다
  useEffect(() => () => { if (image) URL.revokeObjectURL(image.url); }, [image]);
  const imageUrl = image?.url ?? (removeImage ? null : food?.imageUrl ?? null);
  async function save(e: React.FormEvent) {
    e.preventDefault();
    if (await act(() => saveFood(food?.id ?? null, { name, categoryId, removeImage: removeImage && !image }, image?.file ?? null), food ? "고쳤어요" : "음식을 더했어요")) onDone();
  }
  return (
    <Modal opened onClose={onClose} title={food ? "음식을 고칠까요?" : "음식을 더할까요?"} centered closeButtonProps={{ "aria-label": "닫기" }}>
      <form className={s.form} onSubmit={(e) => void save(e)}>
        <TextInput label="이름" required maxLength={ITEM_LENGTH} placeholder="예: 닭갈비" value={name} onChange={(e) => setName(e.currentTarget.value)} />
        <KindPick label="종류" categories={categories} value={categoryId} onChange={setCategoryId} />
        <div>
          <p>그림</p>
          <div className={f.picture}>
            <span className={f.thumb}><FoodArt food={{ art: food?.art ?? null, imageUrl, tone: categories.find((it) => it.id === categoryId)!.tone }} /></span>
            <FilePick label="그림 고르기" busy={false} onPick={async ([file]) => setImage({ file, url: URL.createObjectURL(file) })} />
            {imageUrl ? <Button variant="default" onClick={() => { setImage(null); setRemoveImage(true); }}>그림 빼기</Button> : null}
          </div>
          <span className={s.meta}>정사각형으로 보여요. 그림이 없으면 종류의 색으로 뚜껑 덮은 접시를 보여요</span>
        </div>
        <div className={s.confirm}><Button variant="default" onClick={onClose}>닫기</Button><Button type="submit" loading={busy} disabled={!name.trim()}>{food ? "고치기" : "더하기"}</Button></div>
      </form>
    </Modal>
  );
}

/** 한 줄에 하나씩 적은 음식을 한꺼번에 넣는다. 넣기 전에 겹치거나 틀린 줄을 알린다 */
export function BulkForm({ categories, foods, onDone, onClose }: { categories: FoodCategory[]; foods: AdminFood[]; onDone: () => void; onClose: () => void }) {
  const [text, setText] = useState(""), [first, setFirst] = useState(categories[0].id), { act, busy } = useAct();
  const names = new Set(foods.map((it) => it.name)), ready: { name: string; categoryId: string }[] = [], known: string[] = [], wrong: string[] = [];
  for (const line of text.split("\n").map((it) => it.trim()).filter(Boolean)) {
    const [name, kind, ...rest] = line.split(/[,\t]/).map((it) => it.trim()), categoryId = kind ? categories.find((it) => it.name === kind)?.id : first;
    if (!name || name.length > ITEM_LENGTH || !categoryId || rest.length) wrong.push(line);
    else if (names.has(name)) known.push(name);
    else { names.add(name); ready.push({ name, categoryId }); }
  }
  async function save(e: React.FormEvent) {
    e.preventDefault();
    if (await act(() => createFoods(ready), `${ready.length}개를 넣었어요`)) onDone();
  }
  return (
    <Modal opened onClose={onClose} title="음식을 한꺼번에 넣을까요?" centered closeButtonProps={{ "aria-label": "닫기" }}>
      <form className={s.form} onSubmit={(e) => void save(e)}>
        <Textarea label="음식" description="한 줄에 하나씩 적어요. 이름 뒤에 쉼표와 종류를 적으면 그 종류로 넣어요" rows={7} placeholder={"닭갈비, 한식\n쭈꾸미볶음, 한식\n타코"} value={text} onChange={(e) => setText(e.currentTarget.value)} />
        <KindPick label="종류를 적지 않은 줄" categories={categories} value={first} onChange={setFirst} />
        <div className={f.found} role="status">
          {ready.length ? <p data-ok="">{ready.length}개를 넣어요</p> : null}
          {known.length ? <p>이미 있어서 건너뛰어요: {known.join(", ")}</p> : null}
          {wrong.length ? <p data-bad="">종류나 이름을 확인해 주세요: {wrong.join(" / ")}</p> : null}
        </div>
        <div className={s.confirm}><Button variant="default" onClick={onClose}>닫기</Button><Button type="submit" loading={busy} disabled={!ready.length}>{ready.length ? `${ready.length}개 넣기` : "넣기"}</Button></div>
      </form>
    </Modal>
  );
}
