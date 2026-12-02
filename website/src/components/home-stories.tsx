import Link from "next/link";

export function HomeStoryRow({
  stories,
}: {
  stories: { id: string }[];
}) {
  return (
    <div className="mt-3 mb-4 flex h-16 items-center justify-start gap-2 overflow-x-auto" dir="ltr">
      {stories.map((story) => (
        <Link
          key={story.id}
          href={`/stories/${story.id}`}
          className="grid h-12 w-12 shrink-0 place-items-center rounded-full border-2 border-foreground bg-surface text-[10px] font-bold text-foreground"
        >
          Story
        </Link>
      ))}
    </div>
  );
}
