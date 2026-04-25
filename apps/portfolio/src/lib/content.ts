/**
 * Portfolio data fetcher.
 *
 * At build time (SSG/ISR), Next.js calls these functions.
 * They fetch directly from GitHub's raw content API — no database, no auth.
 *
 * ISR revalidation is triggered by a GitHub Actions webhook on push to
 * portfolio-content main branch, calling /api/revalidate on this Vercel deployment.
 */

import type { PortfolioDocument, Project } from "@portfolio/contracts";
import { PortfolioDocumentSchema, ProjectSchema } from "@portfolio/contracts";

const REPO_OWNER = process.env.CONTENT_REPO_OWNER!;
const REPO_NAME = process.env.CONTENT_REPO_NAME!;
const REPO_BRANCH = process.env.CONTENT_REPO_BRANCH ?? "main";

// Use authenticated requests in CI/ISR to avoid rate limiting
const GH_TOKEN = process.env.GITHUB_PORTFOLIO_CONTENT_READ_TOKEN;

function rawUrl(path: string): string {
  // Use the REST API instead of the raw CDN for reliable auth and zero-cache reads
  return `https://api.github.com/repos/${REPO_OWNER}/${REPO_NAME}/contents/${path}?ref=${REPO_BRANCH}`;
}

async function fetchRaw(path: string): Promise<Response> {
  const headers: HeadersInit = {
    // This custom media type forces GitHub to return the raw file content instead of JSON metadata
    Accept: "application/vnd.github.raw",
    "X-GitHub-Api-Version": "2022-11-28",
  };

  if (GH_TOKEN) {
    headers.Authorization = `Bearer ${GH_TOKEN}`;
  }

  return fetch(rawUrl(path), {
    headers,
    // ISR: revalidate every 60s as a fallback; the webhook provides immediate push-based revalidation
    next: { revalidate: 60 },
  });
}

export async function getPortfolioDocument(): Promise<PortfolioDocument | null> {
  try {
    const res = await fetchRaw("content/portfolio.json");
    if (!res.ok) return null;
    const json = await res.json();
    return PortfolioDocumentSchema.parse(json);
  } catch (e) {
    console.error("Failed to fetch portfolio document:", e);
    return null;
  }
}

export async function getProject(slug: string): Promise<Project | null> {
  try {
    const res = await fetchRaw(`content/projects/${slug}.json`);
    if (!res.ok) return null;
    const json = await res.json();
    return ProjectSchema.parse(json);
  } catch (e) {
    console.error(`Failed to fetch project ${slug}:`, e);
    return null;
  }
}

export async function getAllProjects(
  refs: PortfolioDocument["projectRefs"],
): Promise<Project[]> {
  const results = await Promise.allSettled(refs.map((r) => getProject(r.slug)));
  return results
    .filter(
      (r): r is PromiseFulfilledResult<Project> =>
        r.status === "fulfilled" && r.value !== null,
    )
    .map((r) => r.value)
    .sort((a, b) => a.order - b.order);
}
