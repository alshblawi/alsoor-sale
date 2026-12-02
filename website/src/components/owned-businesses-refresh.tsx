"use client";

import { useRouter } from "next/navigation";
import { useEffect } from "react";
import { createBrowserSupabase } from "@/lib/supabase/browser";

/// Reloads the account when one of the signed-in owner's businesses changes.
export function OwnedBusinessesRefresh() {
  const router = useRouter();
  useEffect(() => {
    const supabase = createBrowserSupabase();
    let active = true;
    const channel = supabase
      .channel("owned-car-businesses")
      .on(
        "postgres_changes",
        { event: "*", schema: "public", table: "car_businesses" },
        () => {
          if (active) router.refresh();
        },
      )
      .subscribe();
    return () => {
      active = false;
      void supabase.removeChannel(channel);
    };
  }, [router]);
  return null;
}
