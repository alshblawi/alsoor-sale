"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { useState } from "react";
import { isCurrent } from "@/lib/nav";
import { ChevronIcon, NavIcon } from "./nav-icons";

export function ProfileMenu({
  items,
  editor,
  label,
}: {
  items: { href: string; label: string; hint: string; icon: string }[];
  editor: React.ReactNode;
  label: string;
}) {
  const pathname = usePathname();
  const [open, setOpen] = useState<string | null>("/account");
  return (
    <nav className="flex w-full flex-col gap-3" aria-label={label}>
      {items.map((item) => {
        const expanded = open === item.href;
        const active = isCurrent(pathname, item.href);
        return (
          <section key={item.href} className={`panel overflow-hidden ${active ? "ring-2 ring-[#22C55E]" : ""}`}>
            <div className="flex items-stretch">
              <Link
                href={item.href}
                aria-current={active ? "page" : undefined}
                className={`flex flex-1 items-center justify-center gap-2 px-4 py-4 text-base font-semibold ${active ? "text-[#22C55E]" : "text-muted"}`}
              >
                <NavIcon name={item.icon} />
                {item.label}
              </Link>
              <button
                type="button"
                className="inline-flex w-12 items-center justify-center text-muted"
                aria-expanded={expanded}
                aria-label={item.label}
                onClick={() => setOpen(expanded ? null : item.href)}
              >
                <ChevronIcon open={expanded} />
              </button>
            </div>
            <div className={`accordion-panel grid transition-[grid-template-rows] duration-300 ease-out ${expanded ? "grid-rows-[1fr]" : "grid-rows-[0fr]"}`}>
              <div className="overflow-hidden">
                <div className="space-y-4 border-t border-line px-4 py-4">
                  <p className="text-sm text-muted">{item.hint}</p>
                  {item.href === "/account" ? editor : null}
                </div>
              </div>
            </div>
          </section>
        );
      })}
    </nav>
  );
}
