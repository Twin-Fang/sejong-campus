"use client";

import { Button, Checkbox, Group, Paper, SegmentedControl, Select, Stack, TextInput } from "@mantine/core";
import { useEffect, useState, type FormEvent } from "react";
import { BANNER_ARTS, BannerFace, bannerProps } from "@/components/banner/Banner";
import { FEATURE_GROUPS } from "@/components/features";
import { createBanner, getAdminPromotions, type BannerArt, type BannerPlace } from "@/lib/api";
import { PROMOTIONS } from "@/lib/promotion";
import { toast, toastError } from "@/lib/toast";
import { FilePick } from "../promotions/[id]/FilePick";
import { useFail, useLoad } from "../useLoad";
import { PLACES } from "./places";

type Target = "PROMOTION" | "SCREEN" | "URL";
const SCREENS = FEATURE_GROUPS.map(({ title, items }) => ({ group: title, items: items.map(({ href, label }) => ({ value: href, label })) }));

// 관리자가 보는 창의 폭과 상관없이 폭 360인 휴대폰과 넓은 화면의 배너 크기로 보인다. 높이는 banner.module.css의 값이다
const PHONE = { width: 320, maxWidth: "100%", height: 112 }, WIDE = { width: "100%", minWidth: 900, maxWidth: 1136, height: 116 };

/** 배너를 만든다. 학생에게 보일 모습을 바로 본다 */
export function BannerForm({ onDone, onClose }: { onDone: () => void; onClose: () => void }) {
  const fail = useFail(), { data: promotions } = useLoad(getAdminPromotions), [busy, setBusy] = useState(false);
  const [smallText, setSmallText] = useState(""), [title, setTitle] = useState(""), [art, setArt] = useState<BannerArt>("PINK"), [image, setImage] = useState<{ file: File; url: string } | null>(null);
  const [target, setTarget] = useState<Target>("PROMOTION"), [url, setUrl] = useState(""), [places, setPlaces] = useState<BannerPlace[]>(["HOME"]), [startsOn, setStartsOn] = useState(""), [endsOn, setEndsOn] = useState("");
  // 고른 그림의 미리 보기 주소는 다 쓰면 돌려준다
  useEffect(() => () => { if (image) URL.revokeObjectURL(image.url); }, [image]);
  const open = promotions?.filter((it) => !it.stopped && it.stage !== "ENDED").map((it) => ({ value: `${PROMOTIONS}/${it.id}`, label: it.title })) ?? [];
  const preview = { smallText, title: title || "큰 글을 적어 주세요", art, imageUrl: image?.url ?? null };
  async function save(e: FormEvent) {
    e.preventDefault();
    if (!url) return toastError("누르면 갈 곳을 골라 주세요.");
    if (!places.length) return toastError("보일 자리를 골라 주세요.");
    setBusy(true);
    try {
      await createBanner({ smallText, title, art, url: url.trim(), places, startsOn, endsOn }, image?.file ?? null);
      toast("배너를 올렸어요");
      onDone();
    } catch (err) {
      toastError(fail(err, "지금은 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요."));
      setBusy(false);
    }
  }
  return (
    <Group align="start" gap="xl">
      <form onSubmit={(e) => void save(e)} style={{ flex: "1 1 420px", maxWidth: 620 }}>
        <Stack>
          <TextInput label="작은 글" maxLength={14} placeholder="예: 1월 4일까지" value={smallText} onChange={(e) => setSmallText(e.target.value)} />
          <TextInput label="큰 글" required maxLength={28} placeholder="예: 커피 10잔을 추첨으로 나눠요" description="두 줄 안으로 짧게 적어 주세요" inputWrapperOrder={["label", "input", "description", "error"]} value={title} onChange={(e) => setTitle(e.target.value)} />
          <Select label="그림" allowDeselect={false} disabled={image !== null} data={Object.entries(BANNER_ARTS).map(([value, { label }]) => ({ value, label }))} value={art} onChange={(next) => setArt(next as BannerArt)} />
          <Group>
            <FilePick label={image ? "그림 바꾸기" : "그림 올리기"} busy={false} onPick={async ([file]) => setImage({ file, url: URL.createObjectURL(file) })} />
            {image ? <Button variant="default" onClick={() => setImage(null)}>올린 그림 빼기</Button> : <span>가로 720, 세로 600</span>}
          </Group>
          <div>
            <p>누르면 갈 곳</p>
            <SegmentedControl aria-label="누르면 갈 곳" mt={6} mb={10} value={target} onChange={(next) => { setTarget(next as Target); setUrl(""); }} data={[{ value: "PROMOTION", label: "이벤트" }, { value: "SCREEN", label: "우리 화면" }, { value: "URL", label: "다른 주소" }]} />
            {target === "PROMOTION" ? <Select aria-label="이벤트 고르기" placeholder={open.length ? "이벤트를 골라 주세요" : "먼저 이벤트를 만들어 주세요"} searchable data={open} value={url || null} onChange={(next) => setUrl(next ?? "")} />
              : target === "SCREEN" ? <Select aria-label="화면 고르기" placeholder="화면을 골라 주세요" searchable data={SCREENS} value={url || null} onChange={(next) => setUrl(next ?? "")} />
              : <TextInput aria-label="다른 주소" type="url" placeholder="https://" maxLength={500} value={url} onChange={(e) => setUrl(e.target.value)} />}
          </div>
          <Checkbox.Group label="보일 자리" description="공지, 채팅, 시간표에는 걸지 않아요" value={places} onChange={(next) => setPlaces(next as BannerPlace[])}>
            <Group mt="xs">{Object.entries(PLACES).map(([value, label]) => <Checkbox key={value} value={value} label={label} />)}</Group>
          </Checkbox.Group>
          <Group grow align="start">
            <TextInput label="시작하는 날" type="date" required value={startsOn} onChange={(e) => setStartsOn(e.target.value)} />
            <TextInput label="끝나는 날" type="date" required min={startsOn} description="끝나는 날까지 보여요" inputWrapperOrder={["label", "input", "description", "error"]} value={endsOn} onChange={(e) => setEndsOn(e.target.value)} />
          </Group>
          <Group><Button type="submit" loading={busy}>배너 올리기</Button><Button variant="default" onClick={onClose}>닫기</Button></Group>
        </Stack>
      </form>
      <Paper withBorder p="lg" style={{ flex: "0 1 360px" }}>
        <h3 style={{ margin: "0 0 12px" }}>휴대폰에서 이렇게 보여요</h3>
        <div {...bannerProps(preview)} style={PHONE}><BannerFace banner={preview} /></div>
      </Paper>
      <Paper withBorder p="lg" style={{ flex: "1 1 100%", minWidth: 0 }}>
        <h3 style={{ margin: "0 0 12px" }}>넓은 화면에서 이렇게 보여요</h3>
        <div style={{ overflowX: "auto" }}><div {...bannerProps(preview)} style={WIDE}><BannerFace banner={preview} /></div></div>
        {image ? <p>넓은 화면에서는 그림의 위아래가 잘려요. 꼭 보여야 하는 것은 가운데에 넣어 주세요.</p> : null}
      </Paper>
    </Group>
  );
}
