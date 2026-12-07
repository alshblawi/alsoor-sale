"use client";

import { useEffect, useState } from "react";
import { createBrowserSupabase } from "@/lib/supabase/browser";

type Row = {
  id: string;
  sender_id: string | null;
  body: string | null;
  created_at: string | null;
  kind: string | null;
};

export function LiveThread({
  id,
  userId,
  initial,
}: {
  id: string;
  userId: string;
  initial: Row[];
}) {
  const [rows, setRows] = useState(initial);
  useEffect(() => {
    setRows(initial);
  }, [initial]);
  useEffect(() => {
    const supabase = createBrowserSupabase();
    const channel = supabase
      .channel(`messages:${id}`)
      .on(
        "postgres_changes",
        { event: "INSERT", schema: "public", table: "messages", filter: `conversation_id=eq.${id}` },
        (payload) => {
          const row = payload.new as Row;
          if (row.kind && row.kind !== "text") return;
          setRows((current) => (current.some((item) => item.id === row.id) ? current : [...current, row]));
        },
      )
      .subscribe();
    return () => {
      void supabase.removeChannel(channel);
    };
  }, [id]);
  return (
    <ol className="flex flex-col gap-3">
      {rows.filter((row) => row.kind === "text" || row.kind === null).map((row) => {
        const mine = row.sender_id === userId;
        return (
          <li key={row.id} className={`max-w-[80%] rounded-[14px] px-4 py-3 text-start ${mine ? "ms-auto bg-[#000000] text-white" : "bg-surface shadow-[var(--shadow)]"}`}>
            <p dir="auto" className="whitespace-pre-wrap text-start">{row.body}</p>
          </li>
        );
      })}
    </ol>
  );
}
