import { StoryViewer } from "@/components/feed/StoryViewer";

export default async function StoryPage({ params }: { params: Promise<{ memberId: string }> }) {
  const { memberId } = await params;
  return <StoryViewer key={memberId} memberId={memberId} />;
}
