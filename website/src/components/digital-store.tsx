import { filsToKwd, storeCopy, storeImageUrl, type StoreCopy } from "@/lib/digital-stores";
import { publicHttpsUrl } from "@/lib/store-website";

export function StoreDirectory({
  locale,
  stores,
  query,
  error,
}: {
  locale: "ar" | "en";
  stores: {
    slug: string;
    name: string;
    theme_color: string;
    logo_path?: string | null;
    store_type?: string | null;
    external_website_url?: string | null;
    display_order?: number | null;
  }[];
  query: string;
  error?: string | null;
}) {
  const copy = storeCopy(locale);
  const visible = stores.filter((store) => {
    const logo = storeImageUrl(store.logo_path);
    const website = publicHttpsUrl(store.external_website_url);
    return Boolean(logo && website);
  });
  return (
    <section className="space-y-3 rounded-3xl bg-surface p-3 text-foreground">
      <h1 className="text-2xl font-extrabold tracking-tight">{copy.title}</h1>
      <form method="get" action="/categories/digital-stores">
        <label className="grid gap-1 text-sm font-bold">
          <span>{copy.search}</span>
          <input
            name="q"
            defaultValue={query}
            aria-label={copy.search}
            placeholder={copy.search}
            className="field"
          />
        </label>
      </form>
      {error ? (
        <div className="space-y-2">
          <p className="text-sm text-[var(--danger)]">{error}</p>
          <form method="get" action="/categories/digital-stores">
            <button className="btn btn-line" type="submit">
              {locale === "ar" ? "إعادة المحاولة" : "Try again"}
            </button>
          </form>
        </div>
      ) : visible.length === 0 ? (
        <p className="text-sm text-muted">{copy.empty}</p>
      ) : null}
      <ul className="grid grid-cols-2 gap-2 min-[390px]:grid-cols-4">
        {visible.map((store) => {
          const logo = storeImageUrl(store.logo_path);
          const website = publicHttpsUrl(store.external_website_url);
          if (!logo || !website) return null;
          return (
            <li key={store.slug} className="min-w-0">
              <a
                href={website}
                target="_blank"
                rel="noopener noreferrer"
                className="flex h-full flex-col gap-1"
              >
                <span className="grid aspect-square place-items-center overflow-hidden rounded-2xl border border-line bg-surface p-1.5">
                  {/* eslint-disable-next-line @next/next/no-img-element */}
                  <img src={logo} alt="" className="max-h-full max-w-full object-contain" />
                </span>
                <span className="line-clamp-2 text-center text-[13px] font-bold leading-4 text-foreground">
                  {store.name}
                </span>
              </a>
            </li>
          );
        })}
      </ul>
    </section>
  );
}

export function StoreMark({ name, color }: { name: string; color: string }) {
  const letter = name.trim().slice(0, 1) || "A";
  return (
    <span
      className="grid h-14 w-14 shrink-0 place-items-center rounded-full text-lg font-bold text-white"
      style={{ background: color }}
    >
      {letter}
    </span>
  );
}

export function StoreBanner({ color, path }: { color: string; path?: string | null }) {
  const image = storeImageUrl(path);
  return (
    <div className="aspect-[3/1] overflow-hidden rounded-3xl" style={{ background: image ? undefined : color }}>
      {image ? (
        // eslint-disable-next-line @next/next/no-img-element
        <img src={image} alt="" className="h-full w-full object-cover" />
      ) : null}
    </div>
  );
}

export function PriceLabel({ base, current, copy }: { base: number; current: number; copy: StoreCopy }) {
  return (
    <p className="font-bold" dir="ltr">
      {filsToKwd(current)} KWD
      {current < base ? <span className="ms-2 text-sm text-muted line-through">{filsToKwd(base)}</span> : null}
      <span className="sr-only">{copy.payment}</span>
    </p>
  );
}
