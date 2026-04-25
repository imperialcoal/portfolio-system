import type { Profile } from "@portfolio/contracts";

interface Props { profile: Profile }

export function AboutSection({ profile }: Props) {
  if (!profile.bio) return null;
  return (
    <section id="about">
      <p className="section-label">About</p>
      <div className="prose-portfolio whitespace-pre-line text-gray-300 leading-relaxed">
        {profile.bio}
      </div>
    </section>
  );
}
