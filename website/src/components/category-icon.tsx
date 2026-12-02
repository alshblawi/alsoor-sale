export function CategoryIcon({ slug, className = "h-6 w-6" }: { slug: string; className?: string }) {
  return (
    <svg viewBox="0 0 24 24" className={className} fill="none" stroke="currentColor" strokeWidth="1.7" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
      {icon(slug)}
    </svg>
  );
}

function icon(slug: string) {
  switch (slug) {
    case "vehicles":
      return (
        <>
          <path d="M4 15h16l-1.2-4.2a2 2 0 0 0-1.9-1.3H7.1a2 2 0 0 0-1.9 1.3L4 15Z" />
          <path d="M6 15v2M18 15v2M7 12.5 8.2 8h7.6L17 12.5" />
          <circle cx="7.5" cy="16.5" r="1.2" />
          <circle cx="16.5" cy="16.5" r="1.2" />
        </>
      );
    case "real-estate":
      return (
        <>
          <path d="M4 11.5 12 4l8 7.5" />
          <path d="M7 10.5V20h10v-9.5" />
          <path d="M11 20v-5h2v5" />
        </>
      );
    case "electronics":
      return (
        <>
          <rect x="4" y="5" width="16" height="11" rx="1.5" />
          <path d="M8 20h8M12 16v4" />
        </>
      );
    case "contracting":
      return (
        <>
          <path d="M4 20h16" />
          <path d="M7 20V9l5-3 5 3v11" />
          <path d="M10 20v-4h4v4" />
        </>
      );
    case "services":
      return (
        <>
          <path d="M14.5 6.5a3.5 3.5 0 0 0-4.8 4.8L4 17l3 3 5.7-5.7a3.5 3.5 0 0 0 4.8-4.8L15 12l-3-3 2.5-2.5Z" />
        </>
      );
    case "camping":
      return (
        <>
          <path d="M4 19 12 5l8 14" />
          <path d="M9 19l3-5 3 5" />
          <path d="M3 19h18" />
        </>
      );
    case "sports":
      return (
        <>
          <circle cx="12" cy="12" r="8" />
          <path d="M12 4c2.2 2.4 3.4 5 3.4 8S14.2 17.6 12 20M12 4c-2.2 2.4-3.4 5-3.4 8s1.2 5.6 3.4 8M4.8 8.5h14.4M4.8 15.5h14.4" />
        </>
      );
    case "animals":
      return (
        <>
          <circle cx="6.5" cy="8" r="2" />
          <circle cx="17.5" cy="8" r="2" />
          <circle cx="8" cy="15" r="2" />
          <circle cx="16" cy="15" r="2" />
          <ellipse cx="12" cy="13" rx="3.2" ry="2.6" />
        </>
      );
    case "fashion-men":
    case "fashion-women":
    case "fashion-children":
    case "fashion-family":
      return (
        <>
          <path d="M8 7.5 12 5l4 2.5-1.2 2.2H9.2L8 7.5Z" />
          <path d="M9 10.2 7 20h10l-2-9.8" />
        </>
      );
    case "games":
      return (
        <>
          <rect x="3" y="9" width="18" height="8" rx="3" />
          <path d="M8 13h3M9.5 11.5v3M16 12.2h.1M18 14.2h.1" />
        </>
      );
    case "gifts":
      return (
        <>
          <rect x="4" y="10" width="16" height="9" rx="1" />
          <path d="M4 14h16M12 10v9" />
          <path d="M12 10c-2 0-3.5-1.6-3.5-3S10 5 12 7c2-2 3.5-1.4 3.5 0S14 10 12 10Z" />
        </>
      );
    case "furniture":
      return (
        <>
          <path d="M5 12V8.5A2.5 2.5 0 0 1 7.5 6h9A2.5 2.5 0 0 1 19 8.5V12" />
          <path d="M4 12h16v4H4zM7 16v3M17 16v3" />
        </>
      );
    case "jobs":
      return (
        <>
          <rect x="3" y="7" width="18" height="12" rx="1.5" />
          <path d="M9 7V5.5A1.5 1.5 0 0 1 10.5 4h3A1.5 1.5 0 0 1 15 5.5V7M3 12h18" />
        </>
      );
    case "education":
      return (
        <>
          <path d="M3 9.5 12 5l9 4.5-9 4.5L3 9.5Z" />
          <path d="M7 12v4.2c0 .5 2.2 1.8 5 1.8s5-1.3 5-1.8V12" />
        </>
      );
    default:
      return (
        <>
          <path d="M4 12h8l2-2h6v8H4z" />
          <circle cx="8" cy="15" r="0.8" fill="currentColor" />
        </>
      );
  }
}
