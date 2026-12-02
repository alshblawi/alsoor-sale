const BLOCKED = "security-check";

export function createClient({
  fetchImpl = globalThis.fetch,
  minIntervalMs = 2000,
  retries = 3,
  sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms)),
  log = () => {},
} = {}) {
  let nextAt = 0;
  return async function request(url, { signal } = {}) {
    for (let attempt = 1; attempt <= retries; attempt += 1) {
      const wait = Math.max(0, nextAt - Date.now());
      if (wait) await sleep(wait);
      nextAt = Date.now() + minIntervalMs;
      try {
        const response = await fetchImpl(url, {
          signal,
          redirect: "follow",
          headers: {
            accept: "text/html",
            "user-agent": "ALSOOR-importer/0.1 (public pages only; no contact lookup)",
          },
        });
        const body = await response.text();
        const blocked = response.status === 401 || response.status === 403
          || /security check|hb-interstitialcaptcha|captcha/i.test(body.slice(0, 5000))
          || /hb-interstitialcaptcha|hb-login/i.test(response.headers.get("www-authenticate") ?? "");
        if (blocked) {
          log({ level: "blocked", url, status: response.status, attempt });
          const error = new Error(BLOCKED);
          error.code = BLOCKED;
          error.status = response.status;
          throw error;
        }
        if (response.status === 429 || response.status >= 500) {
          log({ level: "retry", url, status: response.status, attempt });
          if (attempt === retries) throw new Error(`http-${response.status}`);
          await sleep(minIntervalMs * attempt);
          continue;
        }
        if (!response.ok) throw new Error(`http-${response.status}`);
        log({ level: "fetched", url, status: response.status, attempt });
        return body;
      } catch (error) {
        if (error.code === BLOCKED || attempt === retries) throw error;
        log({ level: "retry", url, status: 0, attempt, message: error.message });
        await sleep(minIntervalMs * attempt);
      }
    }
    throw new Error("unreachable");
  };
}
