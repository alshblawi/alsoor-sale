export const notificationGroups = [
  { id: "messages", types: ["chat_message"] },
  { id: "reactions", types: ["listing_reaction"] },
  { id: "support", types: ["support_reply"] },
  {
    id: "follows",
    types: ["system", "followed_seller_listing", "review_received"],
  },
  {
    id: "listings",
    types: [
      "listing_published",
      "listing_expiring",
      "listing_expired",
      "listing_renewed",
      "listing_moderated",
      "favorite_price_drop",
      "saved_search_match",
    ],
  },
  {
    id: "account",
    types: [
      "job_application_received",
      "job_application_status",
      "company_status",
      "company_invitation",
      "company_transfer",
      "license_expiring",
      "report_update",
      "appeal_update",
      "account_status",
      "campaign",
    ],
  },
] as const;

export type NotificationPreference = {
  notification_type?: string | null;
  in_app_enabled?: boolean | null;
  push_enabled?: boolean | null;
};

/** A group stays on until every one of its types is explicitly disabled. */
export function notificationGroupEnabled(types: readonly string[], rows: NotificationPreference[]) {
  const byType = new Map(rows.map((row) => [row.notification_type, row]));
  return types.some((type) => {
    const row = byType.get(type);
    return !row || row.in_app_enabled !== false || row.push_enabled !== false;
  });
}
