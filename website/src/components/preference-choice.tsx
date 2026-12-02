"use client";

export function PreferenceChoice({
  name,
  value,
  current,
  label,
}: {
  name: string;
  value: string;
  current: string;
  label: string;
}) {
  return (
    <label className="flex items-center justify-between gap-3 rounded-2xl border border-line px-3 py-3 text-sm font-semibold">
      <span>{label}</span>
      <input
        type="radio"
        name={name}
        value={value}
        defaultChecked={current === value}
        className="h-5 w-5"
        onChange={(event) => event.currentTarget.form?.requestSubmit()}
      />
    </label>
  );
}
