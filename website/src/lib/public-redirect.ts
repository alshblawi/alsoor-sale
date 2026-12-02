import { redirect } from "next/navigation";
import { safeInternalPath } from "@/lib/site";

/**
 * Server actions must redirect to a relative path. An absolute production URL
 * makes the action response unreadable and shows "An unexpected response was
 * received from the server." The browser resolves the path on alsoor.shop.
 */
export async function publicRedirect(path: string): Promise<never> {
  redirect(safeInternalPath(path, "/"));
}
