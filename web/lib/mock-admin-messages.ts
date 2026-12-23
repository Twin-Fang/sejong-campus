// 서비스 공지 API의 고정 응답. 새로 고치면 처음으로 돌아간다.
import type { ServiceMessage, ServiceMessages } from "./api";
import { getAdminMe, wait } from "./mock-admin";

let messages: ServiceMessage[] = [
  { id: "m1", title: "오늘 밤 점검해요", body: "밤 11시부터 30분 동안 앱을 쓸 수 없어요.", sentBy: "tester2", recipients: 42, delivered: 40, createdAt: "2026-12-22T18:10:00+09:00" },
];

export async function getServiceMessages(): Promise<ServiceMessages> {
  await getAdminMe();
  return wait({ recipients: 42, messages });
}
export async function sendServiceMessage({ title, body }: Pick<ServiceMessage, "title" | "body">): Promise<ServiceMessage> {
  const { username } = await getAdminMe();
  const sent = { id: `m${messages.length + 1}`, title, body, sentBy: username, recipients: 42, delivered: 40, createdAt: new Date().toISOString() };
  messages = [sent, ...messages];
  return wait(sent);
}
