import type { Meet } from "@/lib/api";
import { toast, toastError } from "@/lib/toast";

export const copyInvite = ({ invitePath }: Pick<Meet, "invitePath">) => void navigator.clipboard.writeText(location.origin + invitePath).then(() => toast("초대 링크를 복사했어요"), () => toastError("링크를 복사하지 못했어요. 다시 시도해 주세요."));
