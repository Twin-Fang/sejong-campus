import { Button, Modal, TextInput } from "@mantine/core";
import { useState } from "react";
import s from "../../members/members.module.css";

export type Asked = {
  title: string; desc: string; label: string; /** 버튼의 글 */ action: string; placeholder?: string; maxLength?: number;
  /** 있으면 이 글을 그대로 적어야 할 수 있다 */ word?: string; run: (value: string) => Promise<boolean>;
};

/** 하기 전에 까닭이나 학번을 적게 한다 */
export function InputModal({ asked, busy, onClose }: { asked: Asked; busy: boolean; onClose: () => void }) {
  const [value, setValue] = useState(""), text = value.trim(), ready = asked.word ? text === asked.word : !!text;
  return (
    <Modal opened onClose={onClose} title={asked.title} centered closeButtonProps={{ "aria-label": "닫기" }}>
      <form className={s.form} onSubmit={(e) => { e.preventDefault(); if (ready) void asked.run(text).then((ok) => { if (ok) onClose(); }); }}>
        <span>{asked.desc}</span>
        <TextInput label={asked.label} placeholder={asked.placeholder} maxLength={asked.maxLength ?? 200} required data-autofocus value={value} onChange={(e) => setValue(e.target.value)} />
        <div className={s.confirm}><Button variant="default" onClick={onClose}>닫기</Button><Button type="submit" loading={busy} disabled={!ready}>{asked.action}</Button></div>
      </form>
    </Modal>
  );
}
