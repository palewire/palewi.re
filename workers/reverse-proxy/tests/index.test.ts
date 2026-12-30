import { describe, expect, it, vi } from "vitest";

import worker, { handleRewrite, type FetchImplementation } from "../src/index";
import config, { productionRoutes } from "../cloudflare.config";
import sites from "../sites.json" with { type: "json" };

const ORIGIN = "http://palewire-docs.s3-website-us-east-1.amazonaws.com";

function request(path: string, init?: RequestInit): Request {
  return new Request(`https://palewi.re${path}`, init);
}

function fetchResponse(response: Response): FetchImplementation {
  return vi.fn().mockResolvedValue(response);
}

describe("docs reverse proxy Worker", () => {
  it.each([
    ["/docs/datawrapper-mcp/", "/datawrapper-mcp/"],
    ["/docs/project/docs/page.html", "/project/docs/page.html"],
    ["/other/docs/page.html", "/other/docs/page.html"],
    ["/docs/search?q=a&page=2", "/search?q=a&page=2"],
  ])("removes /docs only from the start of %s", async (path, upstreamPath) => {
    const fetchMock = fetchResponse(new Response("ok"));
    const response = await handleRewrite(request(path), fetchMock);

    expect(fetchMock).toHaveBeenCalledWith(
      ORIGIN + upstreamPath,
      expect.objectContaining({ method: "GET", redirect: "manual" }),
    );
    expect(response.headers.get("Access-Control-Allow-Origin")).toBe("*");
    expect(await response.text()).toBe("ok");
  });

  it.each([
    ["/project/", "/docs/project/?q=1"],
    [`${ORIGIN}/project/`, "/docs/project/?q=1"],
    ["/project/?from=s3", "/docs/project/?from=s3"],
    ["https://example.com/project/", "https://example.com/project/"],
  ])("rewrites a redirect to %s", async (location, expected) => {
    const fetchMock = fetchResponse(new Response(null, { status: 302, headers: { Location: location } }));
    const response = await handleRewrite(request("/docs/project?q=1"), fetchMock);

    expect(response.status).toBe(302);
    expect(response.headers.get("Location")).toBe(expected);
  });

  it("answers OPTIONS with the CORS headers without contacting S3", async () => {
    const fetchMock = vi.fn();
    const response = await handleRewrite(request("/docs/project/", { method: "OPTIONS" }), fetchMock);

    expect(Object.fromEntries(response.headers)).toEqual({
      "access-control-allow-origin": "*",
      "access-control-allow-methods": "GET, HEAD, OPTIONS",
      "access-control-allow-headers": "Range",
      "access-control-max-age": "86400",
    });
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it("returns 500 when the request to S3 fails", async () => {
    vi.stubGlobal("fetch", vi.fn().mockRejectedValue(new Error("no connection")));
    const response = await worker.fetch(request("/docs/project/"));
    vi.unstubAllGlobals();

    expect(response.status).toBe(500);
    expect(await response.text()).toBe("Error: no connection");
  });

  it("routes every listed site and the live URL settings in production", () => {
    const production = config({ mode: "production", isPreview: false }).worker;

    expect(production.name).toBe("reverse-proxy");
    expect(production.workersDev).toBe(true);
    expect(production.previewUrls).toBe(true);
    expect(productionRoutes).toEqual(sites.map((site) => `palewi.re/docs/${site}*`));
    expect(productionRoutes).toContain("palewi.re/docs/data-journalism-courses*");
    expect(production).toHaveProperty(
      "triggers",
      productionRoutes.map((pattern) => ({ type: "fetch", pattern, zone: "palewi.re" })),
    );
  });

  it("keeps the canary and local modes off the live routes", () => {
    const canary = config({ mode: "startup-canary", isPreview: false }).worker;

    expect(canary.name).toBe("palewire-reverse-proxy-canary");
    expect(canary).not.toHaveProperty("triggers");
    expect(config({ mode: "development", isPreview: false }).worker).not.toHaveProperty("triggers");
    expect(() => config({ mode: "prodution", isPreview: false })).toThrow("Unknown reverse proxy Worker mode");
    expect(() => config({ mode: "production", isPreview: true })).toThrow("named canary mode");
  });
});
