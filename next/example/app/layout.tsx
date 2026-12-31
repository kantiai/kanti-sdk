import type { Metadata, Viewport } from "next"
import type { ReactNode } from "react"
import "./globals.css"

export const metadata: Metadata = {
  title: "The Bell on Marrow Rock",
  description: "A short story that reads itself aloud in your browser."
}
export const viewport: Viewport = { themeColor: "#101827" }

export default function RootLayout({ children }: { children: ReactNode }) {
  return <html lang="en"><body>{children}</body></html>
}
