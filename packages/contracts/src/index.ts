/**
 * @portfolio/contracts
 *
 * Single source of truth for all data models shared between:
 *   - portfolio-system (builder microservice + builder UI)
 *   - portfolio-content (Git CMS repo)
 *   - apps/portfolio (public-facing portfolio page)
 *
 * The Go backend mirrors these as Go structs (see builder/internal/contracts/).
 * Any change here MUST be reflected in the Go structs and regenerate
 * content/schema.ts in portfolio-content.
 */

import { z } from "zod";

// ─── Primitives ──────────────────────────────────────────────────────────────

export const ISODateStringSchema = z.string().datetime({ offset: true });
export type ISODateString = z.infer<typeof ISODateStringSchema>;

export const URLSchema = z.string().url();
export type URL = z.infer<typeof URLSchema>;

// ─── Profile ─────────────────────────────────────────────────────────────────

export const SocialLinkSchema = z.object({
  platform: z.enum(["github", "linkedin", "twitter", "bluesky", "website", "email"]),
  url: URLSchema,
  label: z.string().min(1).max(64),
});
export type SocialLink = z.infer<typeof SocialLinkSchema>;

export const ProfileSchema = z.object({
  name: z.string().min(1).max(128),
  title: z.string().min(1).max(128),
  tagline: z.string().max(256),
  bio: z.string().max(2048),
  avatarUrl: URLSchema.optional(),
  location: z.string().max(128).optional(),
  availableForWork: z.boolean(),
  socials: z.array(SocialLinkSchema),
});
export type Profile = z.infer<typeof ProfileSchema>;

// ─── Skills ──────────────────────────────────────────────────────────────────

export const SkillLevelSchema = z.enum(["learning", "proficient", "expert"]);
export type SkillLevel = z.infer<typeof SkillLevelSchema>;

export const SkillSchema = z.object({
  id: z.string().uuid(),
  name: z.string().min(1).max(64),
  category: z.string().min(1).max(64),
  level: SkillLevelSchema,
  yearsOfExperience: z.number().int().min(0).max(50).optional(),
});
export type Skill = z.infer<typeof SkillSchema>;

// ─── Experience ──────────────────────────────────────────────────────────────

export const ExperienceSchema = z.object({
  id: z.string().uuid(),
  company: z.string().min(1).max(128),
  role: z.string().min(1).max(128),
  startDate: ISODateStringSchema,
  endDate: ISODateStringSchema.optional(), // undefined = current
  description: z.string().max(2048),
  highlights: z.array(z.string().max(256)),
  techStack: z.array(z.string().max(64)),
  companyUrl: URLSchema.optional(),
});
export type Experience = z.infer<typeof ExperienceSchema>;

// ─── Projects ────────────────────────────────────────────────────────────────

export const ProjectStatusSchema = z.enum([
  "active",
  "archived",
  "in-progress",
  "on-hold",
]);
export type ProjectStatus = z.infer<typeof ProjectStatusSchema>;

export const ProjectSchema = z.object({
  id: z.string().uuid(),
  slug: z.string().regex(/^[a-z0-9-]+$/, "Slug must be lowercase alphanumeric with hyphens"),
  title: z.string().min(1).max(128),
  description: z.string().max(512),
  longDescription: z.string().max(4096).optional(),
  status: ProjectStatusSchema,
  featured: z.boolean(),
  techStack: z.array(z.string().max(64)),
  githubUrl: URLSchema.optional(),
  liveUrl: URLSchema.optional(),
  imageUrl: URLSchema.optional(),
  startDate: ISODateStringSchema,
  endDate: ISODateStringSchema.optional(),
  highlights: z.array(z.string().max(256)),
  order: z.number().int().min(0),
});
export type Project = z.infer<typeof ProjectSchema>;

// ─── Education ───────────────────────────────────────────────────────────────

export const EducationSchema = z.object({
  id: z.string().uuid(),
  institution: z.string().min(1).max(128),
  degree: z.string().min(1).max(128),
  field: z.string().min(1).max(128),
  startDate: ISODateStringSchema,
  endDate: ISODateStringSchema.optional(),
  description: z.string().max(1024).optional(),
  institutionUrl: URLSchema.optional(),
});
export type Education = z.infer<typeof EducationSchema>;

// ─── Root Portfolio Document ──────────────────────────────────────────────────
//
// This is the shape of content/portfolio.json in the portfolio-content repo.
// Every field here has a direct counterpart in the Go PortfolioDocument struct.

export const PortfolioDocumentSchema = z.object({
  /**
   * Schema version — bump this when making breaking changes to the contract.
   * The builder validates against this before committing.
   */
  schemaVersion: z.string().regex(/^\d+\.\d+\.\d+$/),

  /** ISO 8601 timestamp of the last write by the builder */
  lastUpdatedAt: ISODateStringSchema,

  /** The git SHA of the commit that last wrote this file */
  lastCommitSha: z.string().length(40).optional(),

  profile: ProfileSchema,
  skills: z.array(SkillSchema),
  experience: z.array(ExperienceSchema),
  education: z.array(EducationSchema),

  /**
   * Projects are stored here as references (id + slug + order).
   * Full project data lives in content/projects/{slug}.json.
   * The portfolio page fetches project details lazily.
   */
  projectRefs: z.array(
    z.object({
      id: z.string().uuid(),
      slug: z.string(),
      title: z.string(),
      featured: z.boolean(),
      order: z.number().int().min(0),
    })
  ),
});
export type PortfolioDocument = z.infer<typeof PortfolioDocumentSchema>;

// ─── API Types (builder microservice ↔ builder UI) ───────────────────────────

/** Standard API envelope for all builder responses */
export const ApiResponseSchema = <T extends z.ZodTypeAny>(dataSchema: T) =>
  z.discriminatedUnion("ok", [
    z.object({ ok: z.literal(true), data: dataSchema }),
    z.object({ ok: z.literal(false), error: z.string(), code: z.string() }),
  ]);

export type ApiResponse<T> =
  | { ok: true; data: T }
  | { ok: false; error: string; code: string };

/** Request body for updating the portfolio document */
export const UpdatePortfolioRequestSchema = z.object({
  document: PortfolioDocumentSchema,
  commitMessage: z.string().min(1).max(256).optional(),
});
export type UpdatePortfolioRequest = z.infer<typeof UpdatePortfolioRequestSchema>;

/** Request body for upserting a project */
export const UpsertProjectRequestSchema = z.object({
  project: ProjectSchema,
  commitMessage: z.string().min(1).max(256).optional(),
});
export type UpsertProjectRequest = z.infer<typeof UpsertProjectRequestSchema>;

/** Request body for deleting a project */
export const DeleteProjectRequestSchema = z.object({
  slug: z.string(),
  commitMessage: z.string().min(1).max(256).optional(),
});
export type DeleteProjectRequest = z.infer<typeof DeleteProjectRequestSchema>;

// ─── Current schema version ──────────────────────────────────────────────────

export const CURRENT_SCHEMA_VERSION = "1.0.0" as const;

// ─── Re-exports for convenience ──────────────────────────────────────────────

export * from "./empty-state";
