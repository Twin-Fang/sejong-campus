import { notFound } from "next/navigation";
import { Showcase } from "./Showcase";

// 컴포넌트를 모아 보는 화면. 개발에서만 열린다.
export default function Page() {
  if (process.env.NODE_ENV === "production") notFound();
  return <Showcase />;
}
