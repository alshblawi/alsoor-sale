import Link from "next/link";

export default function NotFound() {
  return (
    <section className="py-16">
      <h1 className="text-3xl font-extrabold">404</h1>
      <p className="mt-3 text-muted">هذه الصفحة غير موجودة. This page was not found.</p>
      <Link href="/" className="btn btn-primary mt-6">ALSOOR</Link>
    </section>
  );
}
