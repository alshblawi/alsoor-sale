let lastVisible: boolean | null = null;

function hidden(value: unknown) {
  if (!Array.isArray(value)) return false;
  return value.some((item) => item === "home_slogan");
}

/// Reads the administrator switch from `app_remote_config`.
///
/// The request skips the Next.js data cache so a saved change appears on the
/// next page load. A failed read keeps the last value this process loaded.
export async function homeSloganVisible() {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const key = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;
  if (!url || !key) return lastVisible ?? true;
  try {
    const response = await fetch(
      `${url}/rest/v1/app_remote_config?select=disabled_features,hidden_sections&limit=1`,
      {
        headers: {
          apikey: key,
          Authorization: `Bearer ${key}`,
          Accept: "application/json",
        },
        cache: "no-store",
      },
    );
    if (!response.ok) throw new Error(String(response.status));
    const rows = (await response.json()) as Array<{
      disabled_features?: unknown;
      hidden_sections?: unknown;
    }>;
    const row = rows[0];
    const visible = !hidden(row?.disabled_features) && !hidden(row?.hidden_sections);
    lastVisible = visible;
    return visible;
  } catch {
    return lastVisible ?? true;
  }
}
