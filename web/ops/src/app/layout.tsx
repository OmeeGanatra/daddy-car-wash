import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "Daddy Car Wash — Ops",
  description: "Internal operations console.",
};

export default function RootLayout({
  children,
}: Readonly<{ children: React.ReactNode }>) {
  return (
    <html lang="en-IN">
      <body className="antialiased">{children}</body>
    </html>
  );
}
