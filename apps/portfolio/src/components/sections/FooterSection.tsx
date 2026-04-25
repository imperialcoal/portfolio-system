import type { Profile } from "@portfolio/contracts";

interface Props { profile: Profile }

export function FooterSection({ profile }: Props) {
  return (
    <footer className="border-t border-gray-900 mt-24">
      <div className="max-w-content mx-auto px-6 py-10 flex items-center justify-between gap-4">
        <p className="text-xs text-gray-700">
          {profile.name && `${profile.name} · `}
          {new Date().getFullYear()}
        </p>
        <div className="flex gap-4">
          {profile.socials.map((s) => (
            <a
              key={s.platform}
              href={s.url}
              target="_blank"
              rel="noopener noreferrer"
              className="text-xs text-gray-700 hover:text-gray-400 transition-colors"
            >
              {s.label}
            </a>
          ))}
        </div>
      </div>
    </footer>
  );
}
