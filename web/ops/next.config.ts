import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // A self-contained server for the container Cloud Run runs (D160).
  output: "standalone",
  experimental: {
    serverActions: {
      // Firebase Hosting fronts the Cloud Run service, so actions arrive with
      // these origins while the container sees its own run.app host.
      allowedOrigins: ["dcwash-4013f.web.app", "dcwash-4013f.firebaseapp.com"],
    },
  },
};

export default nextConfig;
