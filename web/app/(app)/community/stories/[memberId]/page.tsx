import { StoryViewer } from "@/components/feed/StoryViewer";

/** story는 먼저 볼 스토리다. 채팅의 스토리 답장에서 온다 */
export default async function StoryPage({ params, searchParams }: { params: Promise<{ memberId: string }>; searchParams: Promise<{ story?: string }> }) {
  const { memberId } = await params, { story } = await searchParams;
  return <StoryViewer key={memberId} memberId={memberId} storyId={story} />;
}
