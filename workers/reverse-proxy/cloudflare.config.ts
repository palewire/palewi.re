import { defineConfig, triggers } from "cf/config";

// Copied from the Cloudflare dashboard on 2026-12-30. Add a new documentation
// site's route here: one added only in the dashboard may be lost on deploy.
export const productionRoutes = [
  "palewi.re/docs/air-quality-index*",
  "palewi.re/docs/atcf-data-parser*",
  "palewi.re/docs/calfire-wildfires*",
  "palewi.re/docs/censusbatchgeocoder*",
  "palewi.re/docs/coding-the-news*",
  "palewi.re/docs/cpi*",
  "palewi.re/docs/data-journalism-courses/*",
  "palewi.re/docs/datawrapper-json-bookmarklet*",
  "palewi.re/docs/datawrapper-mcp*",
  "palewi.re/docs/django-anss-archive*",
  "palewi.re/docs/django-bakery*",
  "palewi.re/docs/django-greeking*",
  "palewi.re/docs/django-internetarchive-storage*",
  "palewi.re/docs/django-postgres-copy*",
  "palewi.re/docs/django-yamlfield*",
  "palewi.re/docs/first-athena-query*",
  "palewi.re/docs/first-automated-chart*",
  "palewi.re/docs/first-basemap*",
  "palewi.re/docs/first-django-admin*",
  "palewi.re/docs/first-github-scraper*",
  "palewi.re/docs/first-llm-classifier*",
  "palewi.re/docs/first-pmtiles-map*",
  "palewi.re/docs/first-pull-request*",
  "palewi.re/docs/first-python-notebook*",
  "palewi.re/docs/first-visual-story*",
  "palewi.re/docs/first-web-scraper*",
  "palewi.re/docs/geodataframe-to-pmtiles*",
  "palewi.re/docs/go-big-with-github-actions*",
  "palewi.re/docs/inciweb-wildfires*",
  "palewi.re/docs/ipsos-credibility-interval*",
  "palewi.re/docs/ire-archive-slide-deck*",
  "palewi.re/docs/isobands*",
  "palewi.re/docs/nasa-wildfires*",
  "palewi.re/docs/news-homepages*",
  "palewi.re/docs/nifc-wildfires*",
  "palewi.re/docs/noaa-wildfires*",
  "palewi.re/docs/nws-aurora*",
  "palewi.re/docs/nws-wwa*",
  "palewi.re/docs/population-exposure*",
  "palewi.re/docs/python-googlegeocoder*",
  "palewi.re/docs/python-muckrock*",
  "palewi.re/docs/refinitiv-data-python-cookbook*",
  "palewi.re/docs/reuters-style*",
  "palewi.re/docs/savepagenow*",
  "palewi.re/docs/storysniffer*",
  "palewi.re/docs/sva-dvc-3342a-slide-deck*",
  "palewi.re/docs/truth-telling-101*",
];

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
