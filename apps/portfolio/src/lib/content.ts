/**
 * Portfolio data fetcher.
 *
 * Reads JSON files directly from the public portfolio-content GitHub repo
 * using raw.githubusercontent.com — no auth required since the repo is public.
 *
 * Unauthenticated requests to GitHub's raw CDN are rate-limited at 60/hour
 * per IP, which is more than sufficient for ISR/build-time fetches. The
 * GitHub App installation token is only used by the builder (write path).
 *
 * ISR revalidation is triggered by a GitHub Actions webhook in portfolio-content
 * on every push to main, calling /api/revalidate on this Vercel deployment.
 */

import type { PortfolioDocument, Project } from "@portfolio/contracts";
import { PortfolioDocumentSchema, ProjectSchema } from "@portfolio/contracts";

const REPO_OWNER = process.env.CONTENT_REPO_OWNER!;
const REPO_NAME = process.env.CONTENT_REPO_NAME!;
const REPO_BRANCH = process.env.CONTENT_REPO_BRANCH ?? "main";

// function rawUrl(path: string): string {
//   // Use the REST API instead of the raw CDN for reliable auth and zero-cache reads
//   return `https://api.github.com/repos/${REPO_OWNER}/${REPO_NAME}/contents/${path}?ref=${REPO_BRANCH}`;
// }

function rawUrl(path: string): string {
  return `https://raw.githubusercontent.com/${REPO_OWNER}/${REPO_NAME}/${REPO_BRANCH}/${path}`;
}

async function fetchRaw(path: string): Promise<Response> {
  return fetch(rawUrl(path), {
    // ISR: revalidate every 60s as a fallback; the webhook is the primary signal.
    // No auth header — portfolio-content is public.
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
