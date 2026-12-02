import Link from "next/link";
import { notFound } from "next/navigation";
import { createPublicClient } from "@/lib/supabase/server";

export default async function StoryPage({
  params,
}: {
  params: Promise<{ id: string }>;
}) {
  const { id } = await params;
  const supabase = createPublicClient();
  const { data } = await supabase
    .from("official_stories")
    .select("id, kind, body, media_path")
    .eq("id", id)
    .maybeSingle();
  if (!data) notFound();
  let media: string | null = null;
  const path = typeof data.media_path === "string" ? data.media_path : "";
  if (path.startsWith("stories/")) {
    const signed = await supabase.storage.from("official-stories").createSignedUrl(path, 3600);
    media = signed.data?.signedUrl ?? null;
  }
  const body = typeof data.body === "string" ? data.body : "";
  return (
    <article className="mx-auto flex max-w-lg flex-col gap-4">
      <Link href="/" className="text-sm font-bold text-foreground">
        ALSOOR
      </Link>
      {media ? (
        // Story media is a short-lived signed address, so the browser loads it directly.
        // eslint-disable-next-line @next/next/no-img-element
        <img src={media} alt="" className="max-h-[70vh] w-full rounded-3xl object-contain" />
      ) : null}
      {body ? <p className="text-lg font-semibold leading-8">{body}</p> : null}
      {data.kind === "text" && !body ? <p>Story</p> : null}
    </article>
  );
}
