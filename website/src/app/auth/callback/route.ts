import { NextResponse } from "next/server";
import { browserRedirect } from "@/lib/site";

function forward(request: Request) {
  const url = new URL(request.url);
  const host = request.headers.get("x-forwarded-host") || request.headers.get("host");
  const target = browserRedirect(`/auth/confirm${url.search}`, host);
  const location = target.startsWith("http") ? target : new URL(target, url.origin);
  return NextResponse.redirect(location);
}

export function GET(request: Request) {
  return forward(request);
}

export function HEAD(request: Request) {
  return forward(request);
}
