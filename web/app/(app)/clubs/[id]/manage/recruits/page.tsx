"use client";

import { use } from "react";
import { BackLink } from "@/components/BackLink";
import c from "@/components/community/community.module.css";
import s from "../../../clubs.module.css";
import { ClubRowsSkeleton } from "../../../ClubSkeleton";
import { ManagedClub } from "../ManagedClub";
import { PostList } from "../PostList";

export default function RecruitsPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  return (
    <ManagedClub id={id} waiting={<ClubRowsSkeleton />}>
      {(club, setClub, grade) => (
        <div className={s.page}>
          <BackLink className={`${c.back} hit`} home={`/clubs/${id}/manage`} />
          <h1>모집과 지원서</h1>
          <PostList club={club} setClub={setClub} type="RECRUIT" leader={grade !== "STAFF"} />
        </div>
      )}
    </ManagedClub>
  );
}
