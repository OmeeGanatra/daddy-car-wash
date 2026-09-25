/**
 * Google APIs, as the service account this container runs as.
 *
 * Cloud Run gives every instance a metadata server that hands out short-lived
 * access tokens for the service's own account, so there is no key file to
 * keep, leak or rotate: what the API may do in Google Cloud is exactly what its
 * account is granted (tools/deploy-api.sh), and nothing is stored to steal.
 */

/** A token source: each call returns a token good for at least a minute. */
export type AccessToken = () => Promise<string>;

/**
 * Tokens from the metadata server, kept until a minute before they lapse, so a
 * burst of uploads or a batch of pushes costs one token request, not one each.
 */
export function serviceAccountToken(): AccessToken {
  let cached: { token: string; expiresAt: number } | undefined;
  return async () => {
    if (cached && cached.expiresAt > Date.now() + 60_000) return cached.token;
    const response = await fetch(
      "http://metadata.google.internal/computeMetadata/v1/instance/service-accounts/default/token",
      { headers: { "Metadata-Flavor": "Google" } },
    );
    if (!response.ok) {
      throw new Error(`Metadata server answered ${response.status}`);
    }
    const body = await response.json() as {
      access_token: string;
      expires_in: number;
    };
    cached = {
      token: body.access_token,
      expiresAt: Date.now() + body.expires_in * 1000,
    };
    return cached.token;
  };
}
