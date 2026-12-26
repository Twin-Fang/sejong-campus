"use client";

import { useState } from "react";
import { Button } from "@/components/Button";
import { Icon } from "@/components/Icon";
import { Skeleton, Waiting } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import type { LunchSetup, WheelItem } from "@/lib/api";
import { candidatesOf, EMPTY_LUNCH, isGroupOn, isMoney, ITEM_LENGTH, MAX_ITEMS, MAX_PEOPLE, MAX_WEIGHT, MIN_CHOICES, MONEY_FOUND, MONEY_NOTE, NAME_LENGTH, OUTCOME_LENGTH, PASS, switchGroups } from "@/lib/game";
import type { GameMenu } from "@/lib/useGameFoods";
import s from "./game.module.css";

export function MoneyNote({ texts }: { texts: string[] }) {
  const found = texts.some(isMoney);
  return <p className={s.hint} role={found ? "alert" : undefined} data-bad={found ? "" : undefined}>{found ? MONEY_FOUND : MONEY_NOTE}</p>;
}

/** 어디에서 고를지와 어떤 종류를 뺄지. onOpen은 음식을 하나씩 빼는 곳을 연다 */
export function LunchEditor({ lunch, menu, onChange, onOpen, opened }: { lunch: LunchSetup; menu: GameMenu; onChange: (next: LunchSetup) => void; onOpen: () => void; /** 아래에 펼쳐 두었는지 */ opened?: boolean }) {
  const { groups, error, refresh } = menu, on = groups?.filter((it) => isGroupOn(it, lunch)) ?? [], count = groups ? candidatesOf(groups, lunch).length : 0;
  const excluded = lunch.excludedNames.filter((name) => groups?.some((it) => isGroupOn(it, lunch) && it.foods.some((food) => food.name === name)));
  return (
    <div>
      <div className={s.sources} role="group" aria-label="어디에서 고를까요?">
        {[false, true].map((cafeteria) => <button key={String(cafeteria)} type="button" aria-pressed={lunch.cafeteria === cafeteria} onClick={() => { if (lunch.cafeteria !== cafeteria) onChange({ ...EMPTY_LUNCH, cafeteria }); }}>{cafeteria ? "오늘의 교내 식당" : "음식 종류"}</button>)}
      </div>
      {error ? <SectionFailed message={error} onRetry={() => void refresh()} />
        : !groups ? <Waiting><p className={s.count}><b><Skeleton w="8em" /></b></p><div className={s.chips}><Skeleton w="100%" h="44px" radius="8" /></div></Waiting>
        : !groups.length ? <p className={s.hint}>오늘은 고를 메뉴가 없어요. 음식 종류에서 골라 보세요.</p>
        : (
          <>
            <div className={s.count}><b role="status">{count}가지에서 골라요</b><button type="button" onClick={() => onChange(switchGroups(groups, lunch, !on.length))}>{on.length ? "모두 풀기" : "모두 고르기"}</button></div>
            <div className={s.chips} role="group" aria-label={lunch.cafeteria ? "고를 식당" : "고를 종류"}>
              {groups.map((it) => <button key={it.key} type="button" aria-pressed={on.includes(it)} onClick={() => onChange(switchGroups([it], lunch, !on.includes(it)))}>{it.name}</button>)}
            </div>
            <button type="button" className={s.row} aria-expanded={opened} onClick={onOpen}>
              <Icon name="meal" /><span>음식 하나씩 빼기<small>{excluded.length > 2 ? `${excluded[0]} 외 ${excluded.length - 1}개를 뺐어요` : excluded.length ? `${excluded.join(", ")}${object(excluded.at(-1)!)} 뺐어요` : "먹기 싫은 음식을 빼고 돌려요"}</small></span><Icon name={opened ? "down" : "next"} size={20} />
            </button>
          </>
        )}
    </div>
  );
}
/** 받침이 있으면 "을", 없으면 "를" */
const object = (word: string) => ((word.charCodeAt(word.length - 1) - 44032) % 28 > 0 ? "을" : "를");

/** 음식을 찾아 하나씩 뺀다 */
export function FoodPicker({ lunch, menu, onChange }: { lunch: LunchSetup; menu: GameMenu; onChange: (next: LunchSetup) => void }) {
  const [query, setQuery] = useState(""), wanted = query.trim();
  const groups = (menu.groups ?? []).filter((it) => isGroupOn(it, lunch)).map((it) => ({ ...it, foods: it.foods.filter((food) => food.name.includes(wanted)) })).filter((it) => it.foods.length);
  const flip = (name: string) => onChange({ ...lunch, excludedNames: lunch.excludedNames.includes(name) ? lunch.excludedNames.filter((it) => it !== name) : [...lunch.excludedNames, name] });
  return (
    <div className={s.picker}>
      <input type="search" className={s.input} aria-label="음식 이름으로 찾기" placeholder="음식 이름으로 찾기" maxLength={ITEM_LENGTH} value={query} onChange={(e) => setQuery(e.target.value)} />
      {lunch.excludedNames.length ? <button type="button" className={s.reset} onClick={() => onChange({ ...lunch, excludedNames: [] })}>모두 되돌리기</button> : null}
      {groups.length ? groups.map((it) => (
        <section key={it.key}>
          <h3>{it.name}</h3>
          <div className={s.chips}>{it.foods.map(({ name }) => <button key={name} type="button" data-food="" aria-pressed={lunch.excludedNames.includes(name)} aria-label={`${name} 빼기`} onClick={() => flip(name)}>{name}</button>)}</div>
        </section>
      )) : <p className={s.hint}>맞는 음식을 찾지 못했어요. 다른 이름으로 찾아보세요.</p>}
    </div>
  );
}

export function WheelEditor({ items, onChange }: { items: WheelItem[]; onChange: (next: WheelItem[]) => void }) {
  const total = items.reduce((sum, it) => sum + it.weight, 0), change = (at: number, next: Partial<WheelItem>) => onChange(items.map((it, i) => (i === at ? { ...it, ...next } : it)));
  return (
    <div>
      <p className={s.hint}>숫자가 클수록 자주 나와요.</p>
      <ul className={s.edits}>
        {items.map((it, i) => {
          const name = it.name.trim() || `${i + 1}번째 항목`;
          return (
            <li key={i}>
              <input className={s.input} aria-label={`${i + 1}번째 항목`} placeholder="항목" maxLength={ITEM_LENGTH} value={it.name} onChange={(e) => change(i, { name: e.target.value })} />
              <button type="button" className={s.step} aria-label={`${name} 덜 나오게`} disabled={it.weight <= 1} onClick={() => change(i, { weight: it.weight - 1 })}><Icon name="minus" size={18} /></button>
              <b>{it.weight}</b>
              <button type="button" className={s.step} aria-label={`${name} 더 나오게`} disabled={it.weight >= MAX_WEIGHT} onClick={() => change(i, { weight: it.weight + 1 })}><Icon name="plus" size={18} /></button>
              <small>{Math.round((it.weight / total) * 100)}%</small>
              <button type="button" className={s.remove} aria-label={`${name} 지우기`} disabled={items.length <= MIN_CHOICES} onClick={() => onChange(items.filter((_, at) => at !== i))}><Icon name="no" size={18} /></button>
            </li>
          );
        })}
      </ul>
      {items.length < MAX_ITEMS ? <Button onClick={() => onChange([...items, { name: "", weight: 1 }])}>항목 더하기</Button> : null}
      <MoneyNote texts={items.map((it) => it.name)} />
    </div>
  );
}

/** names가 없으면 사람은 방에 있는 학생이라 결과만 적는다 */
export function LadderEditor({ names, outcomes, onChange }: { names?: string[]; outcomes: string[]; onChange: (names: string[], outcomes: string[]) => void }) {
  const people = names ?? [], put = (list: string[], at: number, value: string) => list.map((it, i) => (i === at ? value : it)), without = (list: string[], at: number) => list.filter((_, i) => i !== at);
  return (
    <div>
      <p className={s.hint}>{names ? "사람과 결과를 짝지어 적지 않아도 돼요. 결과는 섞여서 놓여요." : "사람은 방에 들어온 학생이 저절로 들어가요. 결과는 섞여서 놓여요."}</p>
      <ul className={s.edits}>
        {outcomes.map((it, i) => (
          <li key={i}>
            {names ? <input className={s.input} aria-label={`${i + 1}번째 사람`} placeholder="이름" maxLength={NAME_LENGTH} value={people[i]} onChange={(e) => onChange(put(people, i, e.target.value), outcomes)} /> : null}
            <input className={s.input} aria-label={`${i + 1}번째 결과`} placeholder="결과" maxLength={OUTCOME_LENGTH} value={it} onChange={(e) => onChange(people, put(outcomes, i, e.target.value))} />
            {names ? <button type="button" className={s.remove} aria-label={`${people[i].trim() || `${i + 1}번째 사람`} 지우기`} disabled={outcomes.length <= MIN_CHOICES} onClick={() => onChange(without(people, i), without(outcomes, i))}><Icon name="no" size={18} /></button> : null}
          </li>
        ))}
      </ul>
      {names && names.length < MAX_PEOPLE ? <Button onClick={() => onChange([...people, ""], [...outcomes, PASS])}>사람 더하기</Button> : null}
      <MoneyNote texts={[...people, ...outcomes]} />
    </div>
  );
}
