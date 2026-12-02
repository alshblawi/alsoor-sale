"use client";

export default function Error({ error, reset }: { error: Error & { digest?: string }; reset: () => void }) {
  return (
    <section className="py-12">
      <h1 className="text-2xl font-extrabold">تعذر تحميل الصفحة · Something went wrong</h1>
      <p role="alert" className="mt-3 text-sm text-[var(--danger)]">{error.message}</p>
      <button type="button" className="btn btn-primary mt-6" onClick={reset}>
        إعادة المحاولة · Try again
      </button>
    </section>
  );
}
