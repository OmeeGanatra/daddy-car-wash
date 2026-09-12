import { createSessionClient } from "@/lib/supabase/session-client";
import { setConfig } from "@/lib/actions/ops";
import { ConfigRow } from "./config-row";
import { Failure, Instant, PageHeader, Table, Td, Th } from "@/components/ui";

/**
 * The numbers the business runs on.
 *
 * Every value here changes what a customer is charged or refunded, so each
 * change is audited with the old value kept — "what was it before" is the
 * first question asked when one of these turns out to be wrong.
 */

export const dynamic = "force-dynamic";

type Setting = {
  key: string;
  value: unknown;
  description: string | null;
  updated_at: string;
  profiles: { full_name: string | null } | null;
};

export default async function ConfigPage() {
  const supabase = await createSessionClient();
  const { data, error } = await supabase
    .from("app_config")
    .select("key, value, description, updated_at, profiles(full_name)")
    .order("key", { ascending: true });

  const settings = (data ?? []) as unknown as Setting[];

  return (
    <div className="mx-auto max-w-5xl">
      <PageHeader
        title="Configuration"
        subtitle="Policy values, read live by the pricing and cancellation functions. Every change is audited."
      />

      {error ? (
        <Failure message={error.message} />
      ) : (
        <Table>
          <thead>
            <tr>
              <Th>Setting</Th>
              <Th>Value</Th>
              <Th>Last changed</Th>
            </tr>
          </thead>
          <tbody>
            {settings.map((setting) => (
              <tr key={setting.key}>
                <Td>
                  <div className="font-mono text-xs">{setting.key}</div>
                  {setting.description && (
                    <div className="mt-0.5 max-w-md text-xs text-warm-500">
                      {setting.description}
                    </div>
                  )}
                </Td>
                <Td>
                  <ConfigRow
                    settingKey={setting.key}
                    initial={JSON.stringify(setting.value)}
                    save={async (key, value) => {
                      "use server";
                      return setConfig(key, value);
                    }}
                  />
                </Td>
                <Td>
                  <Instant at={setting.updated_at} />
                  <div className="text-xs text-warm-500">
                    {setting.profiles?.full_name ?? "system"}
                  </div>
                </Td>
              </tr>
            ))}
          </tbody>
        </Table>
      )}
    </div>
  );
}
