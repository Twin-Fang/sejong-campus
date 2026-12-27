import { PostDetail } from "@/components/feed/PostDetail";

export default async function FeedPostPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  return <PostDetail key={id} id={id} />;
}
