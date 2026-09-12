import { NAV } from "@/lib/nav";

/// M0 shell. Each card becomes its own route as the module behind it lands.
export default function DashboardHome() {
  const moduleCount = NAV.reduce((n, s) => n + s.items.length, 0);

  return (
    <div className="mx-auto max-w-5xl">
      <h1 className="text-3xl font-bold tracking-tight">Operations</h1>
      <p className="mt-1 text-sm text-warm-600 dark:text-navy-200">
        {moduleCount} modules. Each becomes a route as it is built; this shell
        exists so the information architecture is agreed before any of it is.
      </p>

      <div className="mt-8 space-y-8">
        {NAV.map((section) => (
          <section key={section.title}>
            <h2 className="mb-3 text-xs font-semibold uppercase tracking-wider text-warm-400">
              {section.title}
            </h2>
            <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
              {section.items.map((item) => (
                <article
                  key={item.href}
                  className="rounded-lg border border-warm-200 bg-white p-4
                             dark:border-navy-700 dark:bg-navy-800"
                >
                  <h3 className="text-sm font-semibold">{item.label}</h3>
                  <p className="mt-1 text-xs leading-relaxed text-warm-600 dark:text-navy-200">
                    {item.description}
                  </p>
                </article>
              ))}
            </div>
          </section>
        ))}
      </div>
    </div>
  );
}
