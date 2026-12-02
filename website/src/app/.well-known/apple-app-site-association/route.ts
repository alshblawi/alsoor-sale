const association = {
  applinks: {
    apps: [],
    details: [
      {
        appIDs: ["BAR8TLGBG6.com.alsoor.app"],
        components: [
          {
            "/": "/s/*",
            comment: "Listing share links",
          },
        ],
      },
      {
        appID: "BAR8TLGBG6.com.alsoor.app",
        paths: ["/s/*"],
      },
    ],
  },
};

export function GET() {
  return Response.json(association, {
    headers: {
      "Content-Type": "application/json",
      "Cache-Control": "public, max-age=3600",
    },
  });
}
