import { changeNotificationSettings, type NotificationSettings } from "./api";

/** 알림 하나를 켜거나 끈다. 묶음이 꺼져 있으면 하나를 켤 때 묶음도 켜고, 함께 켜지면 안 되는 나머지는 끈다 */
export function changeKind(settings: NotificationSettings, domainCode: string, code: string, on: boolean): Promise<NotificationSettings> {
  const domain = settings.domains.find((it) => it.code === domainCode)!;
  if (domain.enabled) return changeNotificationSettings({ kinds: { [code]: on } });
  return changeNotificationSettings({ kinds: Object.fromEntries(domain.kinds.map((it) => [it.code, it.code === code])), domains: { [domainCode]: true } });
}
