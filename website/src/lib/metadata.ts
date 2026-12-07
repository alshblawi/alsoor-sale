import type { Metadata } from "next";
import { absolutePreviewImage } from "./listing-share";
import { HOME_DESCRIPTION, HOME_TITLE, SITE_NAME, languageUrl } from "./site";

export function publicMetadata(input: {
  title: string;
  description: string;
  path: string;
  absoluteTitle?: boolean;
  image?: string | null;
  imageWidth?: number | null;
  imageHeight?: number | null;
  imageType?: string | null;
  listing?: boolean;
}): Metadata {
  const canonical = languageUrl(input.path, "ar");
  const image = previewImage(input);
  return {
    title: input.absoluteTitle ? { absolute: input.title } : input.title,
    description: input.description,
    keywords: [
      "السور",
      "ALSOOR",
      "السور ALSOOR",
      "موقع السور",
      "تطبيق السور",
      "السور للبيع والشراء",
      "ALSOOR",
      "ALSOOR classifieds",
    ],
    alternates: {
      canonical,
      languages: {
        ar: canonical,
        en: languageUrl(input.path, "en"),
        "x-default": canonical,
      },
    },
    openGraph: {
      type: "website",
      siteName: SITE_NAME,
      title: input.title,
      description: input.description,
      url: canonical,
      locale: "ar_KW",
      alternateLocale: ["en_US"],
      ...(image ? { images: [image] } : {}),
    },
    twitter: {
      card: "summary_large_image",
      title: input.title,
      description: input.description,
      ...(image ? { images: [image.url] } : {}),
    },
  };
}

function previewImage(input: {
  image?: string | null;
  imageWidth?: number | null;
  imageHeight?: number | null;
  imageType?: string | null;
  title: string;
  listing?: boolean;
}) {
  const url = absolutePreviewImage(input.image);
  if (url.startsWith("https://")) {
    return {
      url,
      alt: input.title,
      ...(input.imageWidth && input.imageHeight
        ? { width: input.imageWidth, height: input.imageHeight }
        : {}),
      ...(input.imageType ? { type: input.imageType } : {}),
    };
  }
  if (input.listing) return null;
  return { url: "/alsoor-sale-icon.png", width: 1254, height: 1254, alt: SITE_NAME };
}

export const homeMetadata = publicMetadata({
  title: HOME_TITLE,
  description: HOME_DESCRIPTION,
  path: "/",
  absoluteTitle: true,
});
