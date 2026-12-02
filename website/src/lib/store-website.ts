/** A public HTTPS address. The host is lowercased; the rest stays as entered. */
export function publicHttpsUrl(raw: string | null | undefined) {
  const text = (raw ?? "").trim();
  if (!text || /[\s\\]/.test(text)) return null;
  let url: URL;
  try {
    url = new URL(text);
  } catch {
    return null;
  }
  if (url.protocol !== "https:" || url.username || url.password) return null;
  const host = url.hostname.toLowerCase();
  if (blockedHost(host)) return null;
  const rest = text.slice("https://".length);
  const authority = rest.split("/")[0] ?? "";
  const hostPart = authority.split(":")[0] ?? "";
  if (hostPart.toLowerCase() !== host) return null;
  if (hostPart === host) return text;
  return `https://${host}${rest.slice(hostPart.length)}`;
}

function blockedHost(host: string) {
  if (
    host === "localhost" ||
    host.endsWith(".localhost") ||
    host.endsWith(".local") ||
    host.endsWith(".internal") ||
    host.includes(":") ||
    host.includes("[") ||
    !host.includes(".")
  ) {
    return true;
  }
  const parts = host.split(".");
  if (parts.length === 4 && parts.every((part) => /^\d+$/.test(part))) {
    const numbers = parts.map((part) => Number(part));
    if (numbers.some((number) => number > 255)) return true;
    const [a, b] = numbers;
    if (a === 0 || a === 10 || a === 127) return true;
    if (a === 169 && b === 254) return true;
    if (a === 192 && b === 168) return true;
    if (a === 172 && b >= 16 && b <= 31) return true;
  }
  return !/^[a-z0-9.-]+$/.test(host);
}
