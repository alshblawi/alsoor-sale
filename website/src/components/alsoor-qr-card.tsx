"use client";

import { useEffect, useRef, useState } from "react";
import { alsoorQrBadge, alsoorQrUrl, renderAlsoorQr } from "@/lib/alsoor-qr";

export function AlsoorQrCard({
  title,
  saveLabel,
  shareLabel,
  savedLabel,
  sharedLabel,
  failedLabel,
}: {
  title: string;
  saveLabel: string;
  shareLabel: string;
  savedLabel: string;
  sharedLabel: string;
  failedLabel: string;
}) {
  const canvas = useRef<HTMLCanvasElement>(null);
  const [notice, setNotice] = useState("");
  const [busy, setBusy] = useState(false);

  useEffect(() => {
    const target = canvas.current;
    if (!target) return;
    const rendered = renderAlsoorQr();
    const cardWidth = rendered.width + 64;
    const cardHeight = rendered.width + 128;
    target.width = cardWidth;
    target.height = cardHeight;
    const context = target.getContext("2d");
    if (!context) return;
    context.fillStyle = "#ffffff";
    context.fillRect(0, 0, cardWidth, cardHeight);
    const image = new ImageData(rendered.pixels, rendered.width, rendered.width);
    context.putImageData(image, 32, 32);
    const icon = new Image();
    icon.onload = () => {
      const place = alsoorQrBadge(rendered.modules, rendered.cell, rendered.quiet);
      const badge = place.badge;
      const x = 32 + place.origin;
      const y = x;
      context.save();
      roundRect(context, x, y, badge, badge, 18);
      context.clip();
      context.drawImage(icon, x, y, badge, badge);
      context.restore();
    };
    icon.src = "/alsoor-sale-icon.png";
    context.fillStyle = "#004F9F";
    context.font = "600 28px sans-serif";
    context.textAlign = "center";
    context.fillText(alsoorQrUrl, cardWidth / 2, rendered.width + 92);
  }, []);

  async function pngFile() {
    const blob = await new Promise<Blob | null>((resolve) => canvas.current?.toBlob(resolve, "image/png"));
    if (!blob) throw new Error("png");
    return new File([blob], "alsoor-shop.png", { type: "image/png" });
  }

  async function save() {
    if (busy) return;
    setBusy(true);
    setNotice("");
    try {
      const file = await pngFile();
      const url = URL.createObjectURL(file);
      const link = document.createElement("a");
      link.href = url;
      link.download = file.name;
      link.click();
      URL.revokeObjectURL(url);
      setNotice(savedLabel);
    } catch {
      setNotice(failedLabel);
    } finally {
      setBusy(false);
    }
  }

  async function share() {
    if (busy) return;
    setBusy(true);
    setNotice("");
    try {
      const file = await pngFile();
      if (navigator.share && navigator.canShare?.({ files: [file] })) {
        await navigator.share({ files: [file], url: alsoorQrUrl, title });
      } else if (navigator.share) {
        await navigator.share({ url: alsoorQrUrl, title });
      } else {
        await navigator.clipboard.writeText(alsoorQrUrl);
      }
      setNotice(sharedLabel);
    } catch (error) {
      if (error instanceof DOMException && error.name === "AbortError") return;
      setNotice(failedLabel);
    } finally {
      setBusy(false);
    }
  }

  return (
    <section className="mx-auto max-w-md rounded-[28px] border border-[#004F9F]/20 bg-surface p-5 shadow-sm">
      <h1 className="mb-4 text-center text-xl font-extrabold">{title}</h1>
      <canvas ref={canvas} className="mx-auto h-auto w-full max-w-[420px] rounded-[24px]" aria-label={alsoorQrUrl} />
      <p className="mt-3 text-center text-sm font-semibold text-[#004F9F]" dir="ltr">{alsoorQrUrl}</p>
      <div className="mt-4 flex justify-center gap-2">
        <button type="button" className="btn btn-primary" onClick={() => void save()} disabled={busy}>{saveLabel}</button>
        <button type="button" className="btn" onClick={() => void share()} disabled={busy}>{shareLabel}</button>
      </div>
      {notice ? <p className="mt-3 text-center text-sm" role="status">{notice}</p> : null}
    </section>
  );
}

function roundRect(context: CanvasRenderingContext2D, x: number, y: number, width: number, height: number, radius: number) {
  context.beginPath();
  context.moveTo(x + radius, y);
  context.arcTo(x + width, y, x + width, y + height, radius);
  context.arcTo(x + width, y + height, x, y + height, radius);
  context.arcTo(x, y + height, x, y, radius);
  context.arcTo(x, y, x + width, y, radius);
  context.closePath();
}
