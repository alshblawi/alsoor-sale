"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { t, type Locale } from "@/lib/i18n";
import { isCurrent } from "@/lib/nav";
import { NavIcon } from "./nav-icons";

export function MobileDock({ locale, signedIn }: { locale: Locale; signedIn: boolean }) {
  const copy = t(locale);
  const pathname = usePathname();
  const add = signedIn ? "/account/listings/new" : "/auth/sign-in?next=/account/listings/new";
  const items = [
    { href: "/", match: "/", label: copy.home, icon: "home" },
    { href: "/categories", match: "/categories", label: copy.categories, icon: "grid" },
    { href: add, match: "/account/listings/new", label: copy.addShort, icon: "plus", primary: true },
    {
      href: signedIn ? "/account/messages" : "/auth/sign-in?next=/account/messages",
      match: "/account/messages",
      label: copy.messages,
      icon: "messages",
    },
    { href: signedIn ? "/account" : "/auth/sign-in", match: "/account", label: copy.account, icon: "user" },
  ] as const;
  return (
    <nav className="dock fixed bottom-3 z-30 rounded-[28px] border border-line bg-surface shadow-[var(--shadow)] lg:hidden" aria-label={copy.menu}>
      <ul className="mx-auto grid h-[4.25rem] max-w-lg grid-cols-5 items-center px-2">
        {items.map((item) => {
          const active = isCurrent(pathname, item.match);
          if ("primary" in item) {
            return (
              <li key={item.match} className="min-w-0">
                <Link
                  href={item.href}
                  prefetch={false}
                  aria-current={active ? "page" : undefined}
                  className={`dock-add mx-auto flex h-[3.35rem] w-full max-w-[4.5rem] flex-col items-center justify-center gap-0.5 rounded-2xl border shadow-[var(--shadow)] ${active ? "border-transparent bg-[var(--brand)] text-[var(--background)]" : "border-line bg-surface text-muted"}`}
                >
                  <PlusIcon />
                  <span className="max-w-full truncate px-0.5 text-[11px] font-extrabold leading-none">{item.label}</span>
                </Link>
              </li>
            );
          }
          return (
            <li key={item.match} className="min-w-0">
              <Link
                href={item.href}
                aria-current={active ? "page" : undefined}
                className={`flex h-14 flex-col items-center justify-center gap-1 rounded-xl px-0.5 text-[11px] font-semibold leading-none ${active ? "text-foreground" : "text-muted"}`}
              >
                <NavIcon name={item.icon} />
                <span className="max-w-full truncate">{item.label}</span>
              </Link>
            </li>
          );
        })}
      </ul>
    </nav>
  );
}

function PlusIcon() {
  return (
    <svg viewBox="0 0 24 24" className="h-5 w-5" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true">
      <path d="M12 6v12M6 12h12" />
    </svg>
  );
}
