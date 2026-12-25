// 관리자 알림 API의 고정 응답. 새로 고치면 처음으로 돌아간다.
import type { AlertContact, AlertContactInput, AlertDelivery } from "./api";
import { getAdminMe, wait } from "./mock-admin";

let contacts: AlertContact[] = [
  { id: "a1", name: "테스트관리자1", email: "admin1@example.com", studentId: "20000001", mailEnabled: true, pushEnabled: true, devices: 2 },
  { id: "a2", name: "테스트관리자2", email: "admin2@example.com", studentId: "20000002", mailEnabled: true, pushEnabled: true, devices: null },
];

export async function getAlertContacts() {
  await getAdminMe();
  return wait({ mailReady: true, contacts });
}
export function saveAlertContact(id: string | null, input: AlertContactInput): Promise<void> {
  contacts = id ? contacts.map((it) => (it.id === id ? { ...it, ...input } : it)) : [...contacts, { ...input, id: `a${Date.now()}`, devices: 1 }];
  return wait(undefined);
}
export function deleteAlertContact(id: string): Promise<void> {
  contacts = contacts.filter((it) => it.id !== id);
  return wait(undefined);
}
export const testAlertContact = () => wait<AlertDelivery>({ mail: "SENT", pushed: 2 });
