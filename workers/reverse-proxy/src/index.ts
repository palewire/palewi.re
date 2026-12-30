// Serves every palewi.re/docs/* site from an S3 website bucket.
const ORIGIN_URL = "http://palewire-docs.s3-website-us-east-1.amazonaws.com";

export type FetchImplementation = (input: string, init?: RequestInit) => Promise<Response>;

export async function handleRewrite(
  originalRequest: Request,
  fetchImplementation: FetchImplementation = fetch,
): Promise<Response> {
  if (originalRequest.method === "OPTIONS") {
    return new Response(null, {
      headers: {
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Methods": "GET, HEAD, OPTIONS",
        "Access-Control-Allow-Headers": "Range",
        "Access-Control-Max-Age": "86400",
      },
    });
  }
  const url = new URL(originalRequest.url);
  const rewriteUrl = ORIGIN_URL + url.pathname.replace(/^\/docs/, "") + url.search;
  const response = await fetchImplementation(rewriteUrl, {
    method: originalRequest.method,
    headers: originalRequest.headers,
    // Hand redirects to the browser so its address gets the trailing slash.
    redirect: "manual",
  });
  const newResponse = new Response(response.body, response);
  newResponse.headers.set("Access-Control-Allow-Origin", "*");

  // S3 knows nothing about /docs, so put it back on redirects within the bucket.
  const location = response.headers.get("Location");
  if (location) {
    const target = new URL(location, rewriteUrl);
    if (target.host === new URL(ORIGIN_URL).host) {
      newResponse.headers.set("Location", "/docs" + target.pathname + (target.search || url.search));
    }
  }
  return newResponse;
}

export default {
  fetch(request: Request): Promise<Response> {
    return handleRewrite(request).catch((error) => new Response(String(error), { status: 500 }));
  },
};
