import { PostDetail } from "@/components/feed/PostDetail";

export default async function FeedPostModal({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  return <PostDetail key={id} id={id} over />;
}
