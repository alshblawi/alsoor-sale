"use client";

import { useFormStatus } from "react-dom";

export function CarBusinessSubmit({ label }: { label: string }) {
  const { pending } = useFormStatus();
  return (
    <button className="btn btn-primary" type="submit" disabled={pending}>
      {label}
    </button>
  );
}
