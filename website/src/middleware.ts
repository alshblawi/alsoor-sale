import { createServerClient } from "@supabase/ssr";
import { NextResponse, type NextRequest } from "next/server";
import { resolveRequestLocale } from "@/lib/request-locale";
import { browserRedirect } from "@/lib/site";

export async function middleware(request: NextRequest) {
  const url = request.nextUrl;
  if (process.env.ALSOOR_ADMIN_ONLY === "true") {
    const pathname = url.pathname === "/" ? "/admin" : url.pathname;
    if (pathname === "/auth/phone") return NextResponse.redirect(new URL("/auth/sign-in", request.url), 303);
    const allowed = [
      "/admin",
      "/auth/sign-in",

      "/account/store/admin",
      "/account/car-business/admin",
    ];
    const detail = /^\/admin\/(?:users|payments)\/[0-9a-f-]{36}$/i.test(pathname);
    if (!allowed.includes(pathname) && !detail) {
      return new NextResponse(null, { status: 404 });
    }
    const requestHeaders = new Headers(request.headers);
    requestHeaders.set("x-alsoor-path", pathname);
    requestHeaders.set("x-alsoor-locale", url.searchParams.get("lang") === "en" ? "en" : "ar");
    const target = url.clone();
    target.pathname = pathname;
    return url.pathname === "/"
      ? NextResponse.rewrite(target, { request: { headers: requestHeaders } })
      : NextResponse.next({ request: { headers: requestHeaders } });
  }
  if (
    url.pathname === "/.well-known/apple-app-site-association" ||
    url.pathname === "/apple-app-site-association"
  ) {
    return NextResponse.next();
  }
  // Fresh visit default is Arabic (RTL). Accept-Language is ignored so an
  // English browser still gets ar until the user (or /en / ?lang=) opts in.
  // A saved alsoor-locale cookie stays authoritative.
  const lang = url.searchParams.get("lang");
  const englishPath = url.pathname === "/en" || url.pathname.startsWith("/en/");
  const locale = resolveRequestLocale({
    langParam: lang,
    pathname: url.pathname,
    cookieLocale: request.cookies.get("alsoor-locale")?.value,
  });
  const savedTheme = request.cookies.get("alsoor-theme")?.value;
  const theme = savedTheme === "dark" || savedTheme === "system" ? savedTheme : "light";
  const country = "KW";
  const visit = request.cookies.get("alsoor-visit")?.value || crypto.randomUUID();

  const requestHeaders = new Headers(request.headers);
  requestHeaders.set("x-alsoor-locale", locale);
  requestHeaders.set("x-alsoor-theme", theme);
  requestHeaders.set("x-alsoor-country", country);
  requestHeaders.set("x-alsoor-visit", visit);
  requestHeaders.set("x-alsoor-path", `${url.pathname}${url.search}`);

  const hasSession = request.cookies.getAll().some((cookie) => cookie.name.startsWith("sb-") && cookie.name.includes("auth-token"));
  let user: { id: string } | null = null;
  let response = NextResponse.next({
    request: { headers: requestHeaders },
  });

  if (hasSession) {
  const supabase = createServerClient(
    process.env.NEXT_PUBLIC_SUPABASE_URL ?? "",
    process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY ?? "",
    {
      cookies: {
        getAll() {
          return request.cookies.getAll();
        },
        setAll(cookiesToSet) {
          cookiesToSet.forEach(({ name, value }) => {
            request.cookies.set(name, value);
          });
          response = NextResponse.next({
            request: { headers: requestHeaders },
          });
          cookiesToSet.forEach(({ name, value, options }) => {
            response.cookies.set(name, value, options);
          });
        },
      },
    },
  );

  try {
    const { data, error } = await supabase.auth.getUser();
    if (!error) user = data.user;
  } catch {
    user = null;
  }
  }
  requestHeaders.set("x-alsoor-user", user?.id ?? "");
  const forwarded = NextResponse.next({
    request: { headers: requestHeaders },
  });
  response.cookies.getAll().forEach((cookie) => {
    forwarded.cookies.set(cookie);
  });
  response = forwarded;

  const serverAction = request.headers.has("next-action");

  if (lang === "en" || lang === "ar") {
    response.cookies.set("alsoor-locale", lang, { path: "/", maxAge: 60 * 60 * 24 * 365, sameSite: "lax" });
  }
  if (!savedTheme) {
    response.cookies.set("alsoor-theme", "light", { path: "/", maxAge: 60 * 60 * 24 * 365, sameSite: "lax" });
  }
  if (url.searchParams.has("country") || !request.cookies.get("alsoor-country")) {
    response.cookies.set("alsoor-country", country, { path: "/", maxAge: 60 * 60 * 24 * 365, sameSite: "lax" });
  }
  if (!request.cookies.get("alsoor-visit")) {
    response.cookies.set("alsoor-visit", visit, { path: "/", sameSite: "lax" });
  }

  if (englishPath) {
    response.cookies.set("alsoor-locale", "en", { path: "/", maxAge: 60 * 60 * 24 * 365, sameSite: "lax" });
  }

  const accountPath = englishPath
    ? url.pathname.slice(3)
    : url.pathname;
  const aliases: Record<string, string> = {
    "/home": "/",
    "/menu/about": "/about",
    "/menu/terms": "/terms",
    "/menu/privacy": "/privacy",
    "/menu/settings": "/settings",
    "/menu/support": "/support",
    "/add-ad": "/account/listings/new",
    "/chats": "/account/messages",
    "/profile": "/account",
    "/menu/favorites": "/account/favorites",
    "/menu/my-ads": "/account/listings",
    "/menu/notifications": "/account/notifications",
    "/menu/follows": "/account/follows",
  };
  const aliased = aliases[accountPath];
  const listingAlias = accountPath.startsWith("/listing/") ? `/listings/${accountPath.slice("/listing/".length)}` : "";
  const sellerAlias = accountPath.startsWith("/seller/") ? `/sellers/${accountPath.slice("/seller/".length)}` : "";
  const destination = aliased || listingAlias || sellerAlias;
  if (!serverAction && destination) {
    const needsAuth = destination === "/account" || destination.startsWith("/account/");
    const path = needsAuth && !user ? `/auth/sign-in?next=${encodeURIComponent(destination)}` : destination;
    return send(request, response, path);
  }
  if (
    !serverAction &&
    (accountPath === "/account/store" ||
      accountPath.startsWith("/account/store/products") ||
      accountPath.startsWith("/account/store/offers") ||
      accountPath.startsWith("/stores"))
  ) {
    const retired = accountPath.startsWith("/stores") ? "/categories/digital-stores" : "/account";
    return send(request, response, retired);
  }
  if (!serverAction && (accountPath === "/account" || accountPath.startsWith("/account/")) && !user) {
    const next = accountPath.startsWith("/account/listings/new") ? "/account/listings/new" : accountPath || "/account";
    return send(request, response, `/auth/sign-in?next=${encodeURIComponent(next)}`);
  }

  if (englishPath) {
    const rewriteUrl = url.clone();
    rewriteUrl.pathname = url.pathname === "/en" ? "/" : url.pathname.slice(3);
    const rewritten = NextResponse.rewrite(rewriteUrl, { request: { headers: requestHeaders } });
    response.cookies.getAll().forEach((cookie) => {
      rewritten.cookies.set(cookie.name, cookie.value);
    });
    if (lang === "en" || lang === "ar" || englishPath) {
      rewritten.cookies.set("alsoor-locale", locale, { path: "/", maxAge: 60 * 60 * 24 * 365, sameSite: "lax" });
    }
    return rewritten;
  }

  return response;
}

function send(request: NextRequest, response: NextResponse, path: string) {
  const host = request.headers.get("x-forwarded-host") || request.headers.get("host");
  const target = browserRedirect(path, host);
  const location = target.startsWith("http") ? target : new URL(target, request.nextUrl.origin);
  const redirected = NextResponse.redirect(location);
  response.cookies.getAll().forEach((cookie) => {
    redirected.cookies.set(cookie);
  });
  return redirected;
}

export const config = {
  matcher: ["/((?!_next/static|_next/image|favicon.ico|.*\\.(?:png|svg|jpg|jpeg|webp|ico)$).*)"],
};
