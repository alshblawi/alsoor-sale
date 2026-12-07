import { readFileSync } from "node:fs";
import path from "node:path";
import type { NextConfig } from "next";

function supabasePublic() {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL || process.env.SUPABASE_URL;
  const key = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY || process.env.SUPABASE_ANON_KEY;
  if (url && key) {
    return {
      url,
      key,
    };
  }
  try {
    const file = path.join(process.cwd(), "..", "config", "supabase.json");
    const raw = JSON.parse(readFileSync(file, "utf8")) as {
      SUPABASE_URL?: string;
      SUPABASE_ANON_KEY?: string;
    };
    return {
      url: raw.SUPABASE_URL ?? "",
      key: raw.SUPABASE_ANON_KEY ?? "",
    };
  } catch {
    return { url: "", key: "" };
  }
}

const supabase = supabasePublic();
const supabaseHost = (() => {
  try {
    return new URL(supabase.url).hostname;
  } catch {
    return "dzbdaizfljhzjcsywcmm.supabase.co";
  }
})();

const nextConfig: NextConfig = {
  output: "standalone",
  experimental: { serverActions: { bodySizeLimit: "6mb" } },
  serverExternalPackages: ["heic-convert", "heic-decode"],
  turbopack: {
    root: path.join(process.cwd()),
  },
  env: {
    NEXT_PUBLIC_SUPABASE_URL: supabase.url,
    NEXT_PUBLIC_SUPABASE_ANON_KEY: supabase.key,
    NEXT_PUBLIC_SITE_URL: "https://alsoor.shop",
  },
  images: {
    remotePatterns: [
      {
        protocol: "https",
        hostname: supabaseHost,
        pathname: "/storage/v1/object/public/**",
      },
    ],
  },
  async redirects() {
    if (process.env.ALSOOR_ADMIN_ONLY === "true") return [];
    return [
      { source: "/home", destination: "/", permanent: true },
      { source: "/listing/:id", destination: "/listings/:id", permanent: true },
      { source: "/seller/:id", destination: "/sellers/:id", permanent: true },
      { source: "/menu/about", destination: "/about", permanent: true },
      { source: "/menu/terms", destination: "/terms", permanent: true },
      { source: "/menu/privacy", destination: "/privacy", permanent: true },
      { source: "/add-ad", destination: "/account/listings/new", permanent: false },
      { source: "/chats", destination: "/account/messages", permanent: false },
      { source: "/profile", destination: "/account", permanent: false },
      { source: "/menu/favorites", destination: "/account/favorites", permanent: false },
      { source: "/menu/my-ads", destination: "/account/listings", permanent: false },
      { source: "/menu/notifications", destination: "/account/notifications", permanent: false },
      { source: "/menu/settings", destination: "/settings", permanent: false },
      { source: "/menu/follows", destination: "/account/follows", permanent: false },
      { source: "/menu/support", destination: "/support", permanent: false },
    ];
  },
};

export default nextConfig;
