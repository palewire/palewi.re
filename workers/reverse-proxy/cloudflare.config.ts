import { defineConfig, triggers } from "cf/config";

import sites from "./sites.json" with { type: "json" };

// sites.json is the master list of documentation sites. Each one gets a route.
// A route added only in the Cloudflare dashboard may be lost on deploy.
export const productionRoutes = sites.map((site) => `palewi.re/docs/${site}*`);

export default defineConfig(({ mode, isPreview }) => {
  if (isPreview) {
    throw new Error("Use the named canary mode instead of Worker Previews.");
  }
  const worker = {
    name: "reverse-proxy",
    entrypoint: "src/index.ts",
    compatibilityDate: "2026-08-24",
    // Both are turned on for the live Worker.
    workersDev: true,
    previewUrls: true,
    observability: { enabled: true, headSamplingRate: 1 },
  };

  switch (mode) {
    case undefined:
    case "production":
      return {
        worker: {
          ...worker,
          triggers: productionRoutes.map((pattern) => triggers.fetch({ pattern, zone: "palewi.re" })),
        },
      };
    case "development":
      return { worker };
    case "startup-canary":
      return {
        worker: { ...worker, name: "palewire-reverse-proxy-canary" },
      };
    default:
      throw new Error(`Unknown reverse proxy Worker mode: ${mode}`);
  }
});
