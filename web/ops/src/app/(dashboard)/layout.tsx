import Link from "next/link";
import { SessionKeeper } from "@/components/session-keeper";
import { NAV } from "@/lib/nav";

export default function DashboardLayout({
  children,
}: Readonly<{ children: React.ReactNode }>) {
  return (
    <div className="flex min-h-screen">
      <SessionKeeper />
      <nav
        className="w-64 shrink-0 border-r border-warm-200 bg-warm-100 p-4
                   dark:border-navy-700 dark:bg-navy-800"
        aria-label="Sections"
      >
        <div className="mb-6 px-2">
          <p className="text-lg font-bold tracking-tight">WASHIT</p>
          <p className="text-xs text-warm-600 dark:text-navy-200">
            Operations
          </p>
        </div>

        {NAV.map((section) => (
          <div key={section.title} className="mb-5">
            <p
              className="px-2 pb-1 text-[11px] font-semibold uppercase
                         tracking-wider text-warm-400"
            >
              {section.title}
            </p>
            <ul>
              {section.items.map((item) => (
                <li key={item.href}>
                  <Link
                    href={item.href}
                    title={item.description}
                    className="block rounded-md px-2 py-1.5 text-sm
                               hover:bg-warm-200 dark:hover:bg-navy-700"
                  >
                    {item.label}
                  </Link>
                </li>
              ))}
            </ul>
          </div>
        ))}
        <div className="mt-6 border-t border-warm-200 pt-4 dark:border-navy-700">
          <a
            href="/logout"
            className="block rounded-md px-2 py-1.5 text-sm text-warm-600
                       hover:bg-warm-200 dark:text-navy-200 dark:hover:bg-navy-700"
          >
            Sign out
          </a>
        </div>
      </nav>

      <main className="flex-1 p-8">{children}</main>
    </div>
  );
}
