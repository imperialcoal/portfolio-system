import type { Experience } from "@portfolio/contracts";

interface Props { experience: Experience[] }

function formatDate(iso: string | Date): string {
  return new Date(iso).toLocaleDateString("en-US", { month: "short", year: "numeric" });
}

export function ExperienceSection({ experience }: Props) {
  const sorted = [...experience].sort(
    (a, b) => new Date(b.startDate).getTime() - new Date(a.startDate).getTime()
  );

  return (
    <section id="experience">
      <p className="section-label">Experience</p>
      <div className="space-y-10">
        {sorted.map((job) => (
          <div key={job.id} className="grid grid-cols-[1fr_auto] gap-4">
            <div>
              <div className="flex items-baseline gap-2 mb-1">
                <h3 className="font-semibold text-gray-100">{job.role}</h3>
                <span className="text-gray-500">·</span>
                {job.companyUrl ? (
                  <a href={job.companyUrl} target="_blank" rel="noopener noreferrer"
                    className="text-gray-400 hover:text-gray-200 transition-colors text-sm">
                    {job.company}
                  </a>
                ) : (
                  <span className="text-gray-400 text-sm">{job.company}</span>
                )}
              </div>

              {job.description && (
                <p className="text-sm text-gray-400 mt-2 mb-3 leading-relaxed">
                  {job.description}
                </p>
              )}

              {job.highlights.length > 0 && (
                <ul className="space-y-1.5 mb-3">
                  {job.highlights.map((h, i) => (
                    <li key={i} className="flex gap-2 text-sm text-gray-400">
                      <span className="text-gray-700 mt-0.5 shrink-0">—</span>
                      <span>{h}</span>
                    </li>
                  ))}
                </ul>
              )}

              {job.techStack.length > 0 && (
                <div className="flex flex-wrap gap-1.5">
                  {job.techStack.map((t) => (
                    <span key={t} className="tag text-xs">{t}</span>
                  ))}
                </div>
              )}
            </div>

            <div className="text-right shrink-0">
              <span className="text-xs text-gray-600 whitespace-nowrap">
                {formatDate(job.startDate)} —{" "}
                {job.endDate ? formatDate(job.endDate) : "Present"}
              </span>
            </div>
          </div>
        ))}
      </div>
    </section>
  );
}
