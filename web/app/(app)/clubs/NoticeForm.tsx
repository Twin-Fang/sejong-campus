import { useRouter } from "next/navigation";
import m from "@/components/market/market.module.css";
import { TextField } from "@/components/TextField";
import { clubApi, type ClubNotice } from "@/lib/api";
import { useKept } from "@/lib/kept";
import { toast } from "@/lib/toast";
import { ClubForm } from "./ClubForm";

/** 공지 쓰기. old를 주면 고친다 */
export function NoticeForm({ clubId, old }: { clubId: string; old?: ClubNotice }) {
  const router = useRouter(), first = { title: old?.title ?? "", content: old?.content ?? "" };
  const [title, setTitle] = useKept("title", first.title), [content, setContent] = useKept("content", first.content);
  async function save() {
    const body = { title: title.trim(), content: content.trim() }, id = old?.id ?? (await clubApi.createNotice(clubId, body)).id;
    if (old) await clubApi.updateNotice(clubId, id, body);
    toast(old ? "공지를 고쳤어요" : "공지를 보냈어요");
    router.replace(`/clubs/${clubId}/notices/${id}`);
  }
  return (
    <ClubForm title={old ? "공지 고치기" : "공지 쓰기"} submit={old ? "고친 공지 저장하기" : "부원에게 공지 보내기"} dirty={title !== first.title || content !== first.content} ready={!!title.trim() && !!content.trim()} onSubmit={save}>
      <p className={m.tip}>{old ? "고쳐도 알림을 다시 보내지 않아요." : "부원과 운영진에게만 보이고 알림이 가요."}</p>
      <TextField label="제목" maxLength={60} value={title} onChange={(e) => setTitle(e.target.value)} />
      <label className={m.area}>내용<textarea rows={10} maxLength={2000} value={content} onChange={(e) => setContent(e.target.value)} /></label>
    </ClubForm>
  );
}
