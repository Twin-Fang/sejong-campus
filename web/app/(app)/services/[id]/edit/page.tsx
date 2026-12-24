"use client";

import { use, useEffect, useState } from "react";
import { FormSkeleton } from "@/components/community/PostSkeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { getMyShowcases, type MyShowcase } from "@/lib/api";
import { reasonOf } from "@/lib/community";
import { ShowcaseForm } from "../../ShowcaseForm";

export default function EditServicePage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  const [found, setFound] = useState<MyShowcase | null | undefined>(undefined), [error, setError] = useState("");
  useEffect(() => {
    let alive = true;
    getMyShowcases().then((list) => { if (alive) setFound(list.find((it) => it.showcase.id === id) ?? null); }, (err) => { if (alive) setError(reasonOf(err)); });
    return () => { alive = false; };
  }, [id]);
  if (error) return <LoadFailed title="서비스를 불러오지 못했어요" desc={error} />;
  if (found === null) return <Missing title="서비스를 찾지 못했어요" />;
  return found ? <ShowcaseForm mine={found} /> : <FormSkeleton />;
}
