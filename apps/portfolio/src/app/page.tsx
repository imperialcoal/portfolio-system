import type { Metadata } from "next";
import { getPortfolioDocument, getAllProjects } from "@/lib/content";
import { HeroSection }       from "@/components/sections/HeroSection";
import { AboutSection }      from "@/components/sections/AboutSection";
import { SkillsSection }     from "@/components/sections/SkillsSection";
import { ExperienceSection } from "@/components/sections/ExperienceSection";
import { ProjectsSection }   from "@/components/sections/ProjectsSection";
import { EducationSection }  from "@/components/sections/EducationSection";
import { FooterSection }     from "@/components/sections/FooterSection";
import { NotFound }          from "@/components/ui/NotFound";

// Revalidate on demand via /api/revalidate webhook; 60s fallback
export const revalidate = 60;

export async function generateMetadata(): Promise<Metadata> {
  const doc = await getPortfolioDocument();
  if (!doc) return {};
  return {
    title: doc.profile.name,
    description: doc.profile.tagline || doc.profile.bio.slice(0, 160),
    openGraph: {
      title: doc.profile.name,
      description: doc.profile.tagline,
      ...(doc.profile.avatarUrl && { images: [doc.profile.avatarUrl] }),
    },
  };
}

export default async function HomePage() {
  const doc = await getPortfolioDocument();

  if (!doc) {
    return <NotFound message="Portfolio content is not available yet." />;
  }

  const projects = await getAllProjects(doc.projectRefs);

  return (
    <div className="min-h-screen">
      <main className="max-w-content mx-auto px-6 py-20 space-y-24">
        <HeroSection profile={doc.profile} />
        <AboutSection profile={doc.profile} />
        {doc.skills.length > 0 && (
          <SkillsSection skills={doc.skills} />
        )}
        {doc.experience.length > 0 && (
          <ExperienceSection experience={doc.experience} />
        )}
        {projects.length > 0 && (
          <ProjectsSection projects={projects} />
        )}
        {doc.education.length > 0 && (
          <EducationSection education={doc.education} />
        )}
      </main>
      <FooterSection profile={doc.profile} />
    </div>
  );
}
