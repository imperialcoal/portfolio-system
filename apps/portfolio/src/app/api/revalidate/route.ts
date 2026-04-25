import { revalidatePath } from "next/cache";
import { NextRequest, NextResponse } from "next/server";

/**
 * POST /api/revalidate
 *
 * Called by a GitHub Actions workflow in portfolio-content whenever
 * a commit is pushed to main. Triggers ISR revalidation of the
 * portfolio home page and all project pages.
 *
 * The request must include the Authorization header:
 *   Authorization: Bearer <REVALIDATE_SECRET>
 */
export async function POST(request: NextRequest) {
  const authHeader = request.headers.get("authorization");
  const token = authHeader?.replace("Bearer ", "");

  if (!token || token !== process.env.REVALIDATE_SECRET) {
    return NextResponse.json({ ok: false, error: "Unauthorized" }, { status: 401 });
  }

  try {
    // Revalidate the home page (includes all sections)
    revalidatePath("/");
    // Revalidate all project detail pages
    revalidatePath("/projects/[slug]", "page");

    console.log("[revalidate] cache purged at", new Date().toISOString());

    return NextResponse.json({ ok: true, revalidated: true, at: Date.now() });
  } catch (err) {
    console.error("[revalidate] error:", err);
    return NextResponse.json({ ok: false, error: "Revalidation failed" }, { status: 500 });
  }
}
