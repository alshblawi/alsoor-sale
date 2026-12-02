export default function Loading() {
  return (
    <div className="space-y-4" aria-busy="true">
      <div className="h-8 w-48 animate-pulse rounded-lg bg-[var(--media)]" />
      <div className="grid grid-cols-2 gap-3 md:grid-cols-3 xl:grid-cols-4">
        {Array.from({ length: 4 }, (_, index) => (
          <div key={index} className="overflow-hidden rounded-2xl border border-line bg-surface">
            <div className="aspect-[4/3] animate-pulse bg-[var(--media)]" />
            <div className="space-y-2 p-3">
              <div className="h-3 w-16 animate-pulse rounded bg-[var(--media)]" />
              <div className="h-4 w-full animate-pulse rounded bg-[var(--media)]" />
              <div className="h-4 w-20 animate-pulse rounded bg-[var(--media)]" />
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}
