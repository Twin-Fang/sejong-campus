"use client";

import { useState, type InputHTMLAttributes, type Ref } from "react";
import { Icon } from "./Icon";
import s from "./ui.module.css";

type Props = InputHTMLAttributes<HTMLInputElement> & { label: string; ref?: Ref<HTMLInputElement> };

/** 이름표가 위에 붙은 입력칸. 이름표가 곧 입력칸의 이름이다. 비밀번호 칸에는 눈 버튼이 붙는다. */
export function TextField(props: Props) {
  return props.type === "password" ? <PasswordField {...props} /> : <PlainField {...props} />;
}

function PlainField({ label, className, ref, ...rest }: Props) {
  return (
    <label className={className ? `${s.field} ${className}` : s.field}>
      {label}
      <input ref={ref} {...rest} />
    </label>
  );
}

/** 버튼이 label 안에 있으면 버튼 이름이 입력칸 이름에 섞여서 밖에 둔다 */
function PasswordField({ className, ...rest }: Props) {
  const [shown, setShown] = useState(false);
  return (
    <div className={className ? `${s.password} ${className}` : s.password}>
      <PlainField {...rest} type={shown ? "text" : "password"} />
      {/* mousedown을 막아야 입력칸의 포커스와 커서, 휴대폰 자판이 그대로다 */}
      <button type="button" aria-label={shown ? "비밀번호 가리기" : "비밀번호 보기"} onMouseDown={(e) => e.preventDefault()} onClick={() => setShown(!shown)}>
        <Icon name={shown ? "eye" : "eyeClosed"} />
      </button>
    </div>
  );
}
