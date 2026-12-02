import Link from "next/link";
import { createClient } from "@/lib/supabase/server";

export async function AddListingLink({ className, children }: { className?: string; children: React.ReactNode }) {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  const href = user ? "/account/listings/new" : "/auth/sign-in?next=/account/listings/new";
  return <Link href={href} className={className}>{children}</Link>;
}
