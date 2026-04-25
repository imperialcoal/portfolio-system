import type { Project } from "@portfolio/contracts";
import Link from "next/link";

interface Props { projects: Project[] }

export function ProjectsSection({ projects }: Props) {
  const featured = projects.filter((p) => p.featured);
  const rest     = projects.filter((p) => !p.featured);

  return (
    <section id="projects">
      <p className="section-label">Projects</p>

      {featured.length > 0 && (
        <div className="space-y-4 mb-8">
          {featured.map((p) => (
            <ProjectCard key={p.id} project={p} prominent />
          ))}
        </div>
      )}

      {rest.length > 0 && (
        <div className="space-y-3">
          {rest.map((p) => (
            <ProjectCard key={p.id} project={p} />
          ))}
        </div>
      )}
    </section>
  );
}

function ProjectCard({ project: p, prominent = false }: { project: Project; prominent?: boolean }) {
  return (
    <Link
      href={`/projects/${p.slug}`}
      className={`group block rounded-lg border border-gray-800 hover:border-gray-700 transition-all p-5
        ${prominent ? "bg-gray-900/40 hover:bg-gray-900/60" : "hover:bg-gray-900/20"}`}
    >
      <div className="flex items-start justify-between gap-3 mb-2">
        <h3 className={`font-semibold text-gray-200 group-hover:text-white transition-colors
          ${prominent ? "text-base" : "text-sm"}`}>
          {p.title}
        </h3>
        <span className="text-gray-700 group-hover:text-gray-400 transition-colors text-sm shrink-0">→</span>
      </div>

      <p className={`text-gray-500 leading-relaxed mb-3 ${prominent ? "text-sm" : "text-xs"}`}>
        {p.description}
      </p>

      <div className="flex flex-wrap gap-1.5">
        {p.techStack.slice(0, 5).map((t) => (
          <span key={t} className="tag text-xs">{t}</span>
        ))}
        {p.techStack.length > 5 && (
          <span className="tag text-xs text-gray-600">+{p.techStack.length - 5}</span>
        )}
      </div>
    </Link>
  );
}
