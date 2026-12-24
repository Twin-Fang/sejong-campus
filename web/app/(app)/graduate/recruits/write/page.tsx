"use client";

import { useSearchParams } from "next/navigation";
import { Suspense } from "react";
import { LabPostForm } from "@/components/labpost/LabPostForm";

function Write() {
  return <LabPostForm labId={useSearchParams().get("lab")} />;
}

export default function RecruitWritePage() {
  return <Suspense><Write /></Suspense>;
}
