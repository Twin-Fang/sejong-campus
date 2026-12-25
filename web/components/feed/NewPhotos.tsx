"use client";

import Link from "next/link";
import { FEED } from "@/app/(app)/community/service";
import c from "@/components/community/community.module.css";
import { Head } from "@/components/community/home/Head";
import { Skeleton, THREE } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import { getFeedPosts } from "@/lib/api";
import { settlePosts, useChanges, useFresh } from "@/lib/feed";
import s from "./feed.module.css";
import { Photo } from "./Photo";

const load = () => getFeedPosts(null, 5).then(({ posts }) => { settlePosts(posts); return posts; });

/** 커뮤니티 첫 화면의 새 사진. 아직 없으면 자리를 만들지 않는다 */
export function NewPhotos() {
  const { value, error, retry } = useFresh(load), { livePosts } = useChanges(), posts = value && livePosts(value);
  if (posts && !posts.length) return null;
  return (
    <section>
      <Head title="새 사진" more="피드" href={FEED} />
      {error ? <SectionFailed className={c.none} message={`새 사진을 불러오지 못했어요. ${error}`} onRetry={retry} /> : (
        <ul className={s.news}>
          {posts ? posts.map((it) => <li key={it.id}><Link href={`/community/feed/${it.id}`} scroll={false} onClick={(e) => e.currentTarget.focus({ preventScroll: true })}><span>{it.photos[0] ? <Photo photo={it.photos[0]} alt="" /> : null}</span><b>{it.author.name}</b></Link></li>)
            : THREE.map((i) => <li key={i} inert><span><Skeleton h="100%" /></span><b><Skeleton w="4em" /></b></li>)}
        </ul>
      )}
    </section>
  );
}
