"use client";

import { useEffect } from "react";

export const themeBootSource = `(function(){try{var match=document.cookie.match(/(?:^|; )alsoor-theme=([^;]*)/);var theme=match?decodeURIComponent(match[1]):"light";var dark=theme==="dark"||(theme==="system"&&window.matchMedia("(prefers-color-scheme: dark)").matches);document.documentElement.classList.toggle("dark",dark);document.documentElement.style.colorScheme=dark?"dark":"light";}catch(e){}})();`;

function savedTheme() {
  const match = document.cookie.match(/(?:^|; )alsoor-theme=([^;]*)/);
  return match ? decodeURIComponent(match[1]) : "light";
}

export function ThemeBoot() {
  useEffect(() => {
    const media = window.matchMedia("(prefers-color-scheme: dark)");
    const apply = () => {
      if (savedTheme() !== "system") return;
      const dark = media.matches;
      document.documentElement.classList.toggle("dark", dark);
      document.documentElement.style.colorScheme = dark ? "dark" : "light";
    };
    apply();
    media.addEventListener("change", apply);
    return () => media.removeEventListener("change", apply);
  }, []);
  return null;
}
