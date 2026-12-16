import type { Metadata, Viewport } from "next";
import localFont from "next/font/local";
import { MotionProvider } from "@/components/MotionProvider";
import "./globals.css";

const plusJakarta = localFont({
  src: [
    {
      path: "./fonts/PlusJakartaSans-SemiBold.ttf",
      weight: "600",
      style: "normal",
    },
    {
      path: "./fonts/PlusJakartaSans-Bold.ttf",
      weight: "700",
      style: "normal",
    },
  ],
  variable: "--font-jakarta",
  display: "swap",
});

const inter = localFont({
  src: [
    {
      path: "./fonts/Inter-Regular.ttf",
      weight: "400",
      style: "normal",
    },
    {
      path: "./fonts/Inter-SemiBold.ttf",
      weight: "600",
      style: "normal",
    },
  ],
  variable: "--font-inter",
  display: "swap",
});

export const metadata: Metadata = {
  metadataBase: new URL("https://florapulse.tech"),
  title: "FloraPulse: Siram Kebun Cukup dari HP",
  description:
    "Nyalakan air kebun dari mana saja atau atur jadwal siram otomatis setiap hari lewat aplikasi Android FloraPulse.",
  openGraph: {
    title: "FloraPulse: Siram Kebun Cukup dari HP",
    description:
      "Nyalakan air kebun dari mana saja atau atur jadwal siram otomatis setiap hari lewat aplikasi Android FloraPulse.",
    url: "https://florapulse.tech",
    siteName: "FloraPulse",
    images: [
      {
        url: "/images/logo.png",
        width: 512,
        height: 512,
        alt: "Logo FloraPulse",
      },
    ],
  },
};

export const viewport: Viewport = {
  width: "device-width",
  initialScale: 1,
};

export default function RootLayout({ children }: LayoutProps<"/">) {
  return (
    <html
      lang="id"
      className={`${plusJakarta.variable} ${inter.variable}`}
    >
      <body>
        <MotionProvider>{children}</MotionProvider>
      </body>
    </html>
  );
}
