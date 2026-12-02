import convert from "heic-convert";
import { NextRequest } from "next/server";

const cache = new Map<string, Uint8Array>();
const cacheLimit = 40;

function listingPath(value: string) {
  const path = value.trim().replace(/^\/+/, "");
  if (!path || path.includes("..") || path.includes("\\") || !/^[A-Za-z0-9._/-]+$/.test(path)) return null;
  if (!/\.(heic|heif)$/i.test(path)) return null;
  return path;
}

export async function GET(request: NextRequest) {
  const path = listingPath(request.nextUrl.searchParams.get("path") ?? "");
  if (!path) return new Response("Invalid image path", { status: 400 });
  const cached = cache.get(path);
  if (cached) {
    return new Response(Buffer.from(cached), {
      headers: {
        "Content-Type": "image/jpeg",
        "Cache-Control": "public, max-age=86400",
      },
    });
  }
  const base = process.env.NEXT_PUBLIC_SUPABASE_URL?.replace(/\/$/, "") ?? "";
  if (!base) return new Response("Image service unavailable", { status: 503 });
  const encoded = path.split("/").map((part) => encodeURIComponent(part)).join("/");
  const upstream = await fetch(`${base}/storage/v1/object/public/listing-images/${encoded}`);
  if (!upstream.ok) return new Response("Image not found", { status: 404 });
  const source = new Uint8Array(await upstream.arrayBuffer());
  const jpeg = new Uint8Array(await convert({ buffer: source, format: "JPEG", quality: 0.82 }));
  if (cache.size >= cacheLimit) {
    const oldest = cache.keys().next().value;
    if (oldest) cache.delete(oldest);
  }
  cache.set(path, jpeg);
  return new Response(Buffer.from(jpeg), {
    headers: {
      "Content-Type": "image/jpeg",
      "Cache-Control": "public, max-age=86400",
    },
  });
}
