/// Admin sign-in.
///
/// Google Workspace SSO through Firebase, so no admin password exists to leak
/// and access is revoked by disabling the Google account. Wired up in M1
/// alongside the Firebase Auth integration; this is the shell.
export default function LoginPage() {
  return (
    <main className="flex min-h-screen items-center justify-center p-8">
      <div
        className="w-full max-w-sm rounded-xl border border-warm-200 bg-white p-8
                   dark:border-navy-700 dark:bg-navy-800"
      >
        <h1 className="text-2xl font-bold tracking-tight">Daddy Car Wash</h1>
        <p className="mt-1 text-sm text-warm-600 dark:text-navy-200">
          Operations console
        </p>

        <button
          type="button"
          disabled
          className="mt-8 w-full rounded-md bg-navy-800 px-4 py-3 text-sm
                     font-semibold text-white disabled:opacity-50
                     dark:bg-cyan-500 dark:text-navy-900"
        >
          Continue with Google
        </button>

        <p className="mt-4 text-xs text-warm-400">
          Restricted to Daddy Car Wash accounts.
        </p>
      </div>
    </main>
  );
}
