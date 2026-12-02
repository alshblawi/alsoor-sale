import { categoryParentSlug } from "./market-catalog.ts";

export function currentPath(pathname: string) {
  const path = pathname.split("?")[0] || "/";
  if (path === "/en") return "/";
  if (path.startsWith("/en/")) return path.slice(3) || "/";
  return path;
}

export function isCurrent(pathname: string, href: string) {
  const path = currentPath(pathname);
  const target = href.split("?")[0] || "/";
  if (path === target) return true;
  if (target === "/categories") return path.startsWith("/categories/");
  if (target === "/support") return path.startsWith("/support/");
  if (target === "/account/messages") return path.startsWith("/account/messages/");
  if (target === "/account/saved-searches") return path.startsWith("/account/saved-searches");
  if (target === "/account/verification") return path.startsWith("/account/verification");
  if (target === "/account/company") return path.startsWith("/account/company");
  if (target === "/account/blocked") return path.startsWith("/account/blocked");
  if (target === "/account/listings") return path.startsWith("/account/listings/") && !path.startsWith("/account/listings/new");
  return false;
}

export function backFallback(pathname: string, search = "") {
  const path = currentPath(pathname);
  const params = new URLSearchParams(search.startsWith("?") ? search.slice(1) : search);
  if (path.startsWith("/account/listings/") && path.endsWith("/edit")) return "/account/listings";
  if (path.startsWith("/account/messages/")) return "/account/messages";
  if (path.startsWith("/categories/")) {
    const slug = path.slice("/categories/".length).split("/")[0] ?? "";
    const sub = params.get("sub");
    if (sub) {
      const subParent = categoryParentSlug(sub);
      if (subParent && subParent !== slug) return `/categories/${subParent}`;
      return `/categories/${slug}`;
    }
    const parent = categoryParentSlug(slug);
    if (parent && parent !== slug) return `/categories/${parent}`;
    return "/categories";
  }
  if (path.startsWith("/support/")) return "/support";
  if (path.startsWith("/listings/") || path.startsWith("/sellers/") || path.startsWith("/auth/")) return "/";
  const parts = path.split("/").filter(Boolean);
  if (parts.length > 1) return `/${parts.slice(0, -1).join("/")}`;
  return "/";
}
