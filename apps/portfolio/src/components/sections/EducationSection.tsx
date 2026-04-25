import type { Education } from "@portfolio/contracts";

interface Props { education: Education[] }

function formatYear(iso: string | Date): string {
  return new Date(iso).getFullYear().toString();
}

export function EducationSection({ education }: Props) {
  const sorted = [...education].sort(
    (a, b) => new Date(b.startDate).getTime() - new Date(a.startDate).getTime()
  );

  return (
    <section id="education">
      <p className="section-label">Education</p>
      <div className="space-y-6">
        {sorted.map((edu) => (
          <div key={edu.id} className="flex justify-between gap-4">
            <div>
              <div className="flex items-baseline gap-2 mb-0.5">
                <h3 className="font-semibold text-gray-200 text-sm">{edu.degree}</h3>
                <span className="text-gray-600 text-xs">in {edu.field}</span>
              </div>
              {edu.institutionUrl ? (
                <a href={edu.institutionUrl} target="_blank" rel="noopener noreferrer"
                  className="text-sm text-gray-500 hover:text-gray-300 transition-colors">
                  {edu.institution}
                </a>
              ) : (
                <p className="text-sm text-gray-500">{edu.institution}</p>
              )}
              {edu.description && (
                <p className="text-xs text-gray-600 mt-1">{edu.description}</p>
              )}
            </div>
            <span className="text-xs text-gray-600 shrink-0">
              {formatYear(edu.startDate)}
              {edu.endDate ? ` — ${formatYear(edu.endDate)}` : " — Present"}
            </span>
          </div>
        ))}
      </div>
    </section>
  );
}
