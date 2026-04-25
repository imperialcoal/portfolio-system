import type { Skill } from "@portfolio/contracts";

interface Props { skills: Skill[] }

const levelDot: Record<string, string> = {
  learning:   "bg-gray-600",
  proficient: "bg-blue-500",
  expert:     "bg-green-500",
};

export function SkillsSection({ skills }: Props) {
  // Group by category
  const grouped = skills.reduce<Record<string, Skill[]>>((acc, skill) => {
    const cat = skill.category;
    if (!acc[cat]) acc[cat] = [];
    acc[cat]!.push(skill);
    return acc;
  }, {});

  return (
    <section id="skills">
      <p className="section-label">Skills</p>
      <div className="space-y-6">
        {Object.entries(grouped).map(([category, items]) => (
          <div key={category}>
            <h3 className="text-xs text-gray-500 mb-3">{category}</h3>
            <div className="flex flex-wrap gap-2">
              {items.map((skill) => (
                <span
                  key={skill.id}
                  title={`${skill.level}${skill.yearsOfExperience ? ` · ${skill.yearsOfExperience}y` : ""}`}
                  className="tag flex items-center gap-1.5"
                >
                  <span className={`w-1.5 h-1.5 rounded-full ${levelDot[skill.level] ?? levelDot.proficient}`} />
                  {skill.name}
                </span>
              ))}
            </div>
          </div>
        ))}
      </div>
      <p className="text-xs text-gray-700 mt-4">
        ● expert · ● proficient · ● learning
      </p>
    </section>
  );
}
