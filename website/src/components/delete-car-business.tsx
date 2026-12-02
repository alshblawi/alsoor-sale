"use client";

import { useState } from "react";
import { deleteCarBusiness, restoreCarBusiness } from "@/app/actions";

export function DeleteCarBusiness({
  id,
  arabic,
  deleted,
}: {
  id: string;
  arabic: boolean;
  deleted: boolean;
}) {
  const [open, setOpen] = useState(false);
  const [pending, setPending] = useState(false);
  if (deleted) {
    return (
      <form
        action={async (formData) => {
          if (pending) return;
          setPending(true);
          await restoreCarBusiness(formData);
        }}
      >
        <input type="hidden" name="id" value={id} />
        <button className="btn btn-line" type="submit" disabled={pending}>
          {arabic ? "استعادة النشاط" : "Restore business"}
        </button>
      </form>
    );
  }
  return (
    <>
      <button className="btn btn-line" type="button" disabled={pending} onClick={() => setOpen(true)}>
        {arabic ? "حذف النشاط" : "Delete business"}
      </button>
      {open ? (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/45 p-4">
          <div className="panel w-full max-w-md space-y-4 p-5" role="dialog" aria-modal="true">
            <h2 className="text-lg font-extrabold">{arabic ? "تأكيد حذف النشاط" : "Confirm business removal"}</h2>
            <p className="leading-7">
              {arabic
                ? "هل أنت متأكد من حذف هذا النشاط؟ سيتم إزالته من قوائم المكاتب والوكالات، ولن يتم حذف إعلانات السيارات الخاصة بالمستخدم."
                : "Are you sure you want to remove this business? It will leave the dealership, agency, and rental directories. This user's car advertisements will not be deleted."}
            </p>
            <div className="flex justify-end gap-2">
              <button className="btn btn-line" type="button" onClick={() => setOpen(false)}>
                {arabic ? "إلغاء" : "Cancel"}
              </button>
              <form
                action={async (formData) => {
                  if (pending) return;
                  setPending(true);
                  await deleteCarBusiness(formData);
                }}
              >
                <input type="hidden" name="id" value={id} />
                <button className="btn btn-primary" type="submit" disabled={pending}>
                  {arabic ? "تأكيد الحذف" : "Confirm removal"}
                </button>
              </form>
            </div>
          </div>
        </div>
      ) : null}
    </>
  );
}
