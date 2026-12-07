"use server";

import { notFound, redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";

export async function signInToAdmin(formData: FormData) {
  if (process.env.ALSOOR_ADMIN_ONLY !== "true") notFound();

  const username = String(formData.get("username") ?? "").trim().toLowerCase();
  const password = String(formData.get("password") ?? "");
  const email = process.env.ALSOOR_ADMIN_LOGIN_EMAIL?.trim();
  const failure = "/auth/sign-in?error=credentials";

  if (!email || username !== process.env.ALSOOR_ADMIN_USERNAME || !password || password.length > 1024) {
    redirect(failure);
  }

  const client = await createClient();
  const { error } = await client.auth.signInWithPassword({ email, password });
  if (error) redirect(failure);

  const admin = await client.rpc("current_user_is_admin");
  if (admin.error || admin.data !== true) {
    await client.auth.signOut({ scope: "local" });
    redirect(failure);
  }

  redirect("/admin");
}

export async function signOutOfAdmin() {
  if (process.env.ALSOOR_ADMIN_ONLY !== "true") notFound();
  const client = await createClient();
  await client.auth.signOut({ scope: "local" });
  redirect("/auth/sign-in");
}
