export const PHONE = /^01\d-\d{3,4}-\d{4}$/;
/** 어떻게 적어도 010-1234-5678 꼴로 바꾼다. 자릿수가 다르면 숫자만 남는다 */
export const dashed = (value: string) => value.replace(/\D/g, "").replace(/^(\d{3})(\d{3,4})(\d{4})$/, "$1-$2-$3");
