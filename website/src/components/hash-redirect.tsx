"use client";

import { useRouter } from "next/navigation";
import { useEffect } from "react";

const exact: Record<string, string> = {
  "/home": "/",
  "/categories": "/categories",
  "/search": "/search",
  "/menu/about": "/about",
  "/menu/terms": "/terms",
  "/menu/privacy": "/privacy",
  "/menu/web-qr": "/qr",
  "/auth/sign-in": "/auth/sign-in",
  "/auth/register": "/auth/register",
  "/add-ad": "/account/listings/new",
  "/chats": "/account/messages",
  "/profile": "/account",
  "/menu/favorites": "/account/favorites",
  "/menu/my-ads": "/account/listings",
  "/menu/notifications": "/account/notifications",
  "/menu/settings": "/settings",
  "/menu/follows": "/account/follows",
  "/menu/support": "/support",
};

export function HashRedirect() {
  const router = useRouter();
  useEffect(() => {
    const hash = window.location.hash;
    if (!hash.startsWith("#/")) return;
    const path = hash.slice(1).split("?")[0];
    if (path.startsWith("/listing/")) {
      router.replace(`/listings/${path.slice("/listing/".length)}`);
      return;
    }
    if (path.startsWith("/seller/")) {
      router.replace(`/sellers/${path.slice("/seller/".length)}`);
      return;
    }
    if (path.startsWith("/categories/")) {
      router.replace(path);
      return;
    }
    const next = exact[path];
    if (next) router.replace(next);
  }, [router]);
  return null;
}
