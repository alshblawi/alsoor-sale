"use client";

import { useEffect } from "react";
import { recommendationCookieValue, rememberSeenIds } from "@/lib/recommendations";

function readCookie(name: string) {
  const prefix = `${name}=`;
  const part = document.cookie.split("; ").find((item) => item.startsWith(prefix));
  return part ? decodeURIComponent(part.slice(prefix.length)) : "";
}

export function RememberRecommendations({
  sessionId,
  ids,
  issuedAt,
  persist,
}: {
  sessionId: string;
  ids: string[];
  issuedAt: number;
  persist: boolean;
}) {
  const signature = ids.join(",");
  useEffect(() => {
    if (!persist || !sessionId || ids.length === 0) return;
    const marker = `${sessionId}:${issuedAt}:${signature}`;
    if (sessionStorage.getItem("alsoor-rec-marker") === marker) return;
    sessionStorage.setItem("alsoor-rec-marker", marker);
    const seen = rememberSeenIds(
      readCookie("alsoor-seen").split(",").map((item) => item.trim()).filter(Boolean),
      ids,
    );
    document.cookie = `alsoor-rec=${encodeURIComponent(recommendationCookieValue(ids, issuedAt, sessionId))}; Path=/; SameSite=Lax`;
    document.cookie = `alsoor-seen=${encodeURIComponent(seen.join(","))}; Path=/; Max-Age=2592000; SameSite=Lax`;
  }, [persist, sessionId, issuedAt, signature, ids]);
  return null;
}
