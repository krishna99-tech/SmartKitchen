import type { Metadata } from "next";
import { Geist, Geist_Mono } from "next/font/google";
import "./globals.css";
import { Sidebar } from "@/components/Sidebar";
import { ThemeProvider } from "@/components/ThemeProvider";
import { NavProvider } from "@/components/NavContext";

const geistSans = Geist({
  variable: "--font-geist-sans",
  subsets: ["latin"],
});

const geistMono = Geist_Mono({
  variable: "--font-geist-mono",
  subsets: ["latin"],
});

export const metadata: Metadata = {
  title: "KitchenOS Admin Portal",
  description: "Unified Fleet, Inventory, and DynamoDB Management Portal for KitchenOS Smart Kitchen Platform",
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en" className="dark scroll-smooth" suppressHydrationWarning>
      <body
        className={`${geistSans.variable} ${geistMono.variable} antialiased bg-zinc-50 dark:bg-black text-zinc-900 dark:text-zinc-100 flex min-h-screen transition-colors`}
      >
        <ThemeProvider>
          <NavProvider>
            <Sidebar />
            <div className="flex-1 flex flex-col min-h-screen min-w-0 overflow-x-hidden">
              {children}
            </div>
          </NavProvider>
        </ThemeProvider>
      </body>
    </html>
  );
}
