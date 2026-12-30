import { defineConfig } from "cf/config";

export default defineConfig(({ mode, isPreview }) => {
  if (isPreview) {
    throw new Error("Use the named canary mode instead of Worker Previews.");
  }
  // No routes are listed yet. The deployed Worker has several on palewi.re,
  // and they must be copied from the Cloudflare dashboard, not guessed.
  // Do not deploy the production mode until they are added here.
  const worker = {
    name: "reverse-proxy",
    entrypoint: "src/index.ts",
    compatibilityDate: "2026-08-24",
    workersDev: false,
    previewUrls: false,
    observability: { enabled: true, headSamplingRate: 1 },
  };

  switch (mode) {
    case undefined:
    case "production":
    case "development":
      return { worker };
    case "startup-canary":
      return {
        worker: { ...worker, name: "palewire-reverse-proxy-canary", workersDev: true, previewUrls: true },
      };
    default:
      throw new Error(`Unknown reverse proxy Worker mode: ${mode}`);
  }
});
