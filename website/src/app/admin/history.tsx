import Link from "next/link";

export type HistoryItem = { id: string; created_at: string };

const formatter = new Intl.DateTimeFormat("ar-KW", {
  dateStyle: "medium", timeStyle: "short", timeZone: "Asia/Kuwait",
});

export function adminDate(value: string | null) {
  return value ? formatter.format(new Date(value)) : "—";
}

export function AdminHistory({ title, items }: {
  title: string;
  items: (HistoryItem & { title: string; detail?: string; href?: string })[];
}) {
  return (
    <section className="rounded-2xl border border-line bg-surface p-4">
      <h2 className="text-xl font-bold">{title} <span className="text-muted">({items.length})</span></h2>
      {items.length === 0 ? <p className="mt-3 text-muted">ما فيه سجلات.</p> : (
        <ul className="mt-2 divide-y divide-[var(--line)]">
          {items.map((item) => (
            <li key={item.id} className="space-y-1 py-3">
              {item.href ? <Link className="font-bold underline" href={item.href}>{item.title}</Link> : <p className="font-bold">{item.title}</p>}
              <p className="whitespace-pre-wrap break-words text-sm text-muted">{item.detail}</p>
              <time className="text-sm text-muted" dateTime={item.created_at}>{adminDate(item.created_at)}</time>
            </li>
          ))}
        </ul>
      )}
    </section>
  );
}
