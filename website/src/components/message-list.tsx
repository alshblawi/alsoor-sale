import { createClient } from "@/lib/supabase/server";

export async function MessageList({ id }: { id: string }) {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  const { data, error } = await supabase
    .from("messages")
    .select("id, sender_id, body, created_at, kind")
    .eq("conversation_id", id)
    .order("created_at", { ascending: true });
  return (
    <div className="space-y-3">
      {error ? <p role="alert" className="text-sm text-[var(--danger)]">{error.message}</p> : null}
      <ol className="space-y-3">
        {(data ?? [])
          .filter((row) => row.kind === "text")
          .map((row) => (
            <li
              key={row.id as string}
              className={`max-w-xl rounded-2xl px-4 py-3 ${row.sender_id === user?.id ? "ms-auto bg-brand text-white" : "bg-surface"}`}
            >
              <p className="whitespace-pre-wrap">{row.body as string}</p>
            </li>
          ))}
      </ol>
    </div>
  );
}
