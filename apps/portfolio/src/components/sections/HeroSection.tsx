import type { Profile } from "@portfolio/contracts";
import Image from "next/image";

interface Props { profile: Profile }

export function HeroSection({ profile }: Props) {
  return (
    <section className="flex flex-col gap-6 animate-fade-up">
      <div className="flex items-start gap-5">
        {profile.avatarUrl && (
          <Image
            src={profile.avatarUrl}
            alt={profile.name}
            width={64}
            height={64}
            className="rounded-full ring-1 ring-gray-800 shrink-0"
          />
        )}
        <div>
          <h1 className="text-2xl font-bold text-gray-100 tracking-tight">
            {profile.name}
          </h1>
          <p className="text-gray-400 mt-0.5">{profile.title}</p>
          {profile.location && (
            <p className="text-sm text-gray-600 mt-1">
              {profile.location}
            </p>
          )}
        </div>
      </div>

      {profile.tagline && (
        <p className="text-xl text-gray-300 font-light leading-relaxed text-balance">
          {profile.tagline}
        </p>
      )}

      <div className="flex items-center gap-1 flex-wrap">
        {profile.availableForWork && (
          <span className="inline-flex items-center gap-1.5 text-xs font-medium text-green-400 bg-green-400/10 border border-green-400/20 px-2.5 py-1 rounded-full mr-3">
            <span className="w-1.5 h-1.5 rounded-full bg-green-400 animate-pulse" />
            Available for work
          </span>
        )}
        {profile.socials.map((s) => (
          <a
            key={s.platform}
            href={s.url}
            target="_blank"
            rel="noopener noreferrer"
            className="text-sm text-gray-500 hover:text-gray-300 transition-colors px-2 py-1"
          >
            {s.label}
          </a>
        ))}
      </div>
    </section>
  );
}
