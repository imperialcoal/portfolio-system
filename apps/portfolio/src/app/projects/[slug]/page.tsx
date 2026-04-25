import type { Metadata } from "next";
import { notFound } from "next/navigation";
import Link from "next/link";
import { getProject, getPortfolioDocument } from "@/lib/content";
import { TagList } from "@/components/ui/TagList";

export const revalidate = 60;

interface Props {
  params: { slug: string };
}

export async function generateStaticParams() {
  const doc = await getPortfolioDocument();
  if (!doc) return [];
  return doc.projectRefs.map((r) => ({ slug: r.slug }));
}

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const project = await getProject(params.slug);
  if (!project) return {};
  return {
    title: project.title,
    description: project.description,
  };
}

export default async function ProjectPage({ params }: Props) {
  const project = await getProject(params.slug);
  if (!project) notFound();

  const statusColor: Record<string, string> = {
    active:      "text-green-400 bg-green-400/10",
    "in-progress": "text-blue-400 bg-blue-400/10",
    archived:    "text-gray-400 bg-gray-400/10",
    "on-hold":   "text-yellow-400 bg-yellow-400/10",
  };

  return (
    <div className="min-h-screen">
      <main className="max-w-content mx-auto px-6 py-20">
        <Link href="/#projects" className="text-sm text-gray-500 hover:text-gray-300 transition-colors mb-8 inline-flex items-center gap-1">
          ← Back
        </Link>

        <article className="mt-6">
          <div className="flex items-start justify-between gap-4 mb-6">
            <h1 className="text-3xl font-bold text-gray-100">{project.title}</h1>
            <span className={`shrink-0 text-xs font-medium px-2.5 py-1 rounded-full ${statusColor[project.status] ?? statusColor.archived}`}>
              {project.status}
            </span>
          </div>

          <p className="text-lg text-gray-300 mb-8 text-balance">{project.description}</p>

          {project.longDescription && (
            <div className="prose-portfolio mb-8 whitespace-pre-line">
              {project.longDescription}
            </div>
          )}

          {project.highlights.length > 0 && (
            <section className="mb-8">
              <h2 className="text-sm font-semibold text-gray-400 mb-3">Highlights</h2>
              <ul className="space-y-2">
                {project.highlights.map((h, i) => (
                  <li key={i} className="flex gap-2 text-sm text-gray-300">
                    <span className="text-gray-600 mt-0.5">—</span>
                    <span>{h}</span>
                  </li>
                ))}
              </ul>
            </section>
          )}

          <section className="mb-8">
            <h2 className="text-sm font-semibold text-gray-400 mb-3">Tech stack</h2>
            <TagList tags={project.techStack} />
          </section>

          <div className="flex gap-3 flex-wrap">
            {project.liveUrl && (
              <a href={project.liveUrl} target="_blank" rel="noopener noreferrer"
                className="inline-flex items-center gap-1.5 text-sm text-gray-300 border border-gray-700 rounded-md px-4 py-2 hover:border-gray-500 hover:text-white transition-colors">
                ↗ Live site
              </a>
            )}
            {project.githubUrl && (
              <a href={project.githubUrl} target="_blank" rel="noopener noreferrer"
                className="inline-flex items-center gap-1.5 text-sm text-gray-300 border border-gray-700 rounded-md px-4 py-2 hover:border-gray-500 hover:text-white transition-colors">
                ⌥ GitHub
              </a>
            )}
          </div>
        </article>
      </main>
    </div>
  );
}
