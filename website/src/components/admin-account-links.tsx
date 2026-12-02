"use client";

import Link from "next/link";
import { useEffect, useState } from "react";

const memoryKey = "alsoor-admin";

export function AdminAccountLinks({
  status,
  storesLabel,
  agenciesLabel,
}: {
  status: "admin" | "member" | "unknown";
  storesLabel: string;
  agenciesLabel?: string;
}) {
  const [show, setShow] = useState(status === "admin");

  useEffect(() => {
    if (status === "admin") {
      sessionStorage.setItem(memoryKey, "1");
      setShow(true);
      return;
    }
    if (status === "member") {
      sessionStorage.removeItem(memoryKey);
      setShow(false);
      return;
    }
    setShow(sessionStorage.getItem(memoryKey) === "1");
  }, [status]);

  if (!show) return null;
  return (
    <div className="flex w-full flex-col gap-1">
      <Link href="/account/store/admin" className="w-full text-center text-sm font-bold">
        {storesLabel}
      </Link>
      {agenciesLabel ? (
        <Link href="/account/car-business/admin" className="w-full text-center text-sm font-bold">
          {agenciesLabel}
        </Link>
      ) : null}
    </div>
  );
}
