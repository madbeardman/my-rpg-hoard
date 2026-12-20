import { appName } from '@hoard/domain'
import './globals.css'

export const metadata = { title: appName }

export default function Layout({ children }: { children: React.ReactNode }) {
  return <html lang="en"><body>{children}</body></html>
}
