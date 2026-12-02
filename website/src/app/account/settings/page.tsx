import { publicRedirect } from "@/lib/public-redirect";

export default async function LegacySettingsPage() {
  await publicRedirect("/settings");
}
