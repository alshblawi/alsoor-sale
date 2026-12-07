/** Values that begin with a digit keep LTR number/unit shaping. */
function startsWithDigit(value: string) {
  return /^[\d٠-٩]/.test(value.trim());
}

/** Shared listing specification grid: label above value for every field. */
export function ListingSpecs({
  specs,
  label,
}: {
  specs: Array<{ key: string; label: string; value: string; icon: string }>;
  label: string;
}) {
  if (!specs.length) return null;
  return (
    <dl
      aria-label={label}
      className="grid grid-cols-2 gap-x-3 gap-y-4 px-2 py-3 sm:grid-cols-3 lg:grid-cols-3"
    >
      {specs.map((spec) => {
        const numeric = startsWithDigit(spec.value);
        return (
          <div key={spec.key} className="flex min-w-0 items-start gap-2">
            <svg
              viewBox="0 0 24 24"
              aria-hidden="true"
              className="mt-0.5 size-5 shrink-0 text-muted"
              fill="none"
              stroke="currentColor"
              strokeWidth="1.7"
              strokeLinecap="round"
              strokeLinejoin="round"
            >
              <path d={spec.icon} />
            </svg>
            <div className="flex min-w-0 flex-col gap-0.5 break-words text-start">
              <dt className="text-xs leading-snug text-muted">{spec.label}</dt>
              <dd className="text-start text-sm font-semibold leading-snug sm:text-base">
                {numeric ? (
                  <bdi dir="ltr">{spec.value}</bdi>
                ) : (
                  <span dir="auto">{spec.value}</span>
                )}
              </dd>
            </div>
          </div>
        );
      })}
    </dl>
  );
}
