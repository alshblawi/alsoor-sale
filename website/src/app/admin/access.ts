import { createClient } from "@/lib/supabase/server";
import { notFound, redirect } from "next/navigation";

export async function requireAdmin() {
  const client = await createClient();
  const { data: { user }, error: authError } = await client.auth.getUser();
  if (authError || !user) redirect("/auth/sign-in?next=%2Fadmin");

  const { data, error } = await client.rpc("current_user_is_admin");
  if (error || data !== true) notFound();
  return { client, user };
}
