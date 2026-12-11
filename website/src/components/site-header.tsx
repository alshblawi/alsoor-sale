"use client";

import Image from "next/image";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { useEffect, useId, useState } from "react";
import { createPortal } from "react-dom";
import { signOut } from "@/app/actions";
import { AppearanceToggle } from "@/components/appearance-toggle";
import { registrationPages } from "@/lib/business-registration";
import { t, type Locale } from "@/lib/i18n";
import type { ThemeName } from "@/lib/preferences";
import { isCurrent } from "@/lib/nav";
import { NavIcon } from "./nav-icons";

export function SiteHeader({
  locale,
  theme,
  signedIn,
}: {
  locale: Locale;
  theme: ThemeName;
  signedIn: boolean;
}) {
  const copy = t(locale);
  const menuId = useId();
  const [open, setOpen] = useState(false);
  const pathname = usePathname();
  const home = pathname === "/";
  useEffect(() => setOpen(false), [pathname]);
  useEffect(() => {
    if (!open) return;
    const previous = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    const onKey = (event: KeyboardEvent) => {
      if (event.key === "Escape") setOpen(false);
    };
    window.addEventListener("keydown", onKey);
    return () => {
      document.body.style.overflow = previous;
      window.removeEventListener("keydown", onKey);
    };
  }, [open]);

  const addHref = signedIn ? "/account/listings/new" : "/auth/sign-in?next=/account/listings/new";
  const links = [
    { href: "/", label: copy.home },
    { href: "/categories", label: copy.categories },
    { href: "/search", label: copy.searchAction },
    { href: "/support", label: copy.support },
  ];
  const accountMenu = [
    { href: "/account/listings", label: copy.myAds, icon: "listings" },
    { href: "/account/listings/new", label: copy.add, icon: "plus" },
    { href: "/account/favorites", label: copy.favorites, icon: "heart" },
    { href: "/account/follows", label: copy.follows, icon: "people" },
    { href: "/account/saved-searches", label: copy.savedSearches, icon: "bookmark" },
    { href: "/account/messages", label: copy.messages, icon: "messages" },
    { href: "/account/notifications", label: copy.notifications, icon: "bell" },
    { href: "/account/company", label: copy.company, icon: "building" },
    { href: "/account/blocked", label: copy.blocked, icon: "block" },
    { href: "/support", label: copy.support, icon: "support" },
    { href: "/support?desk=administration", label: copy.contactAdmin, icon: "contact-admin" },
    ...registrationPages.map((page) => ({
      href: page.href,
      label: locale === "ar" ? page.ar : page.en,
      icon:
        page.icon === "dealership"
          ? "add-dealership"
          : page.icon === "agency"
            ? "add-agency"
            : page.icon === "rental"
              ? "add-rental"
              : page.icon,
    })),
    { href: "/settings", label: copy.settings, icon: "gear" },
  ];
  const guestMenu = [
    { href: "/support", label: copy.support, icon: "support" },
    { href: "/support?desk=administration", label: copy.contactAdmin, icon: "contact-admin" },
    ...registrationPages.map((page) => ({
      href: page.href,
      label: locale === "ar" ? page.ar : page.en,
      icon:
        page.icon === "dealership"
          ? "add-dealership"
          : page.icon === "agency"
            ? "add-agency"
            : page.icon === "rental"
              ? "add-rental"
              : page.icon,
    })),
    { href: "/settings", label: copy.settings, icon: "gear" },
  ];
  const drawerMenu = signedIn ? accountMenu : guestMenu;

  return (
    <header className="sticky top-0 z-30 border-b border-line/80 bg-[color-mix(in_srgb,var(--surface)_88%,transparent)] backdrop-blur-xl">
      <div className="header-bar mx-auto flex w-full max-w-7xl items-center gap-3 px-4 py-3 sm:px-6">
        <Link href="/" aria-label={copy.brand} className="flex min-w-0 items-center gap-2.5">
          <Image src="/alsoor-sale-icon.png" alt="" width={44} height={44} priority className="h-10 w-10 shrink-0" />
          {!home ? (
            <span
              dir={locale === "ar" ? "rtl" : "ltr"}
              className="header-brand-name truncate text-lg font-extrabold tracking-tight sm:text-xl"
            >
              {copy.brand}
            </span>
          ) : null}
        </Link>
        <nav className="ms-4 hidden items-center gap-1 lg:flex" aria-label={copy.menuBrowse}>
          {links.map((link) => {
            const active = isCurrent(pathname, link.href);
            return (
              <Link
                key={link.href}
                href={link.href}
                aria-current={active ? "page" : undefined}
                className={`rounded-full px-3 py-2 text-sm font-semibold ${active ? "bg-[#22C55E] text-white" : "text-muted hover:text-foreground"}`}
              >
                {link.label}
              </Link>
            );
          })}
        </nav>
        <form action="/search" className={`ms-auto min-w-0 flex-1 items-center gap-2 ${home ? "flex" : "hidden lg:flex"}`} role="search">
          <label className="sr-only" htmlFor="header-q">{copy.search}</label>
          <input id="header-q" name="q" type="search" placeholder={home ? copy.homeSearch : copy.search} className="field h-11 min-w-0" />
          <button className="btn btn-ink hidden h-11 shrink-0 px-5 lg:inline-flex" type="submit">{copy.searchAction}</button>
        </form>
        <div className="hidden sm:block">
          <AppearanceToggle theme={theme} lightLabel={copy.light} darkLabel={copy.dark} />
        </div>
        <Link href={addHref} prefetch={false} className="btn btn-primary header-add h-11 px-4">{copy.addShort}</Link>
        <div className="header-tools">
          <div className="sm:hidden">
            <AppearanceToggle theme={theme} lightLabel={copy.light} darkLabel={copy.dark} />
          </div>
          <button
            type="button"
            className="inline-flex h-11 w-11 items-center justify-center rounded-full border border-line bg-surface"
            aria-expanded={open}
            aria-controls={menuId}
            onClick={() => setOpen((value) => !value)}
          >
            <span className="sr-only">{open ? copy.close : copy.menu}</span>
            <MenuIcon open={open} />
          </button>
        </div>
      </div>
      {open ? createPortal(
        <div>
          <button type="button" className="fixed inset-0 z-40 bg-black/45" aria-label={copy.close} onClick={() => setOpen(false)} />
          <nav id={menuId} className="drawer-panel fixed inset-y-0 end-0 z-50 flex w-[min(100%,22rem)] flex-col overflow-y-auto bg-surface px-3 pb-[max(1rem,env(safe-area-inset-bottom))] pt-4 shadow-2xl" aria-label={copy.menu}>
            <div className="mb-2 flex items-center justify-between px-2">
              <p dir={locale === "ar" ? "rtl" : "ltr"} className="text-base font-extrabold tracking-tight">
                {copy.brand}
              </p>
              <button type="button" className="inline-flex h-10 w-10 items-center justify-center rounded-full border border-line" aria-label={copy.close} onClick={() => setOpen(false)}>
                <MenuIcon open />
              </button>
            </div>
            <div className="flex flex-col">
              {drawerMenu.map((item) => (
                <SideLink key={item.href} href={item.href} label={item.label} icon={item.icon} pathname={pathname} onNavigate={() => setOpen(false)} />
              ))}
            </div>
            <div className="mt-auto border-t border-line pt-3">
              {signedIn ? (
                <form action={signOut}>
                  <button className="flex w-full items-center gap-3 px-3 py-3 text-[15px] font-semibold text-[var(--danger)]" type="submit">
                    <NavIcon name="logout" />
                    {copy.logout}
                  </button>
                </form>
              ) : (
                <div className="grid gap-2">
                  <Link href="/auth/sign-in" className="btn btn-line w-full">{copy.signIn}</Link>
                  <Link href="/auth/register" className="btn btn-primary w-full">{copy.register}</Link>
                </div>
              )}
            </div>
          </nav>
        </div>,
        document.body,
      ) : null}
    </header>
  );
}

function SideLink({
  href,
  label,
  icon,
  pathname,
  onNavigate,
}: {
  href: string;
  label: string;
  icon: string;
  pathname: string;
  onNavigate: () => void;
}) {
  const active = isCurrent(pathname, href);
  return (
    <Link
      href={href}
      prefetch={href === "/account/listings/new" ? false : undefined}
      aria-current={active ? "page" : undefined}
      onClick={onNavigate}
      className={`flex items-center gap-3 rounded-2xl px-3 py-3 text-[15px] font-semibold ${active ? "bg-[#22C55E] text-white" : "text-muted"}`}
    >
      <MenuGlyph name={icon} active={active} />
      {label}
    </Link>
  );
}

const TILE_ICONS = new Set([
  "about",
  "find-it",
  "web-qr",
  "support",
  "live-support",
  "contact-admin",
  "add-dealership",
  "add-agency",
  "add-rental",
  "terms",
  "privacy",
]);

function MenuGlyph({ name, active }: { name: string; active: boolean }) {
  if (TILE_ICONS.has(name)) {
    return (
      <Image
        src={`/sidebar-icons/${name}.png`}
        alt=""
        width={40}
        height={40}
        className={`h-10 w-10 shrink-0 overflow-hidden rounded-[13px] object-cover ${active ? "brightness-110" : ""}`}
      />
    );
  }
  return <NavIcon name={name} />;
}

function MenuIcon({ open }: { open: boolean }) {
  return (
    <svg viewBox="0 0 24 24" className="h-5 w-5" fill="none" stroke="currentColor" strokeWidth="1.8" aria-hidden="true">
      {open ? <path d="M6 6l12 12M18 6 6 18" /> : <path d="M4 7h16M4 12h16M4 17h16" />}
    </svg>
  );
}
