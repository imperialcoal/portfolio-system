package config

import (
	"errors"
	"os"
)

type Config struct {
	Port string
	Env  string

	// AdminSecret is checked against the login form submission and the
	// session cookie on every protected request.
	AdminSecret string

	// GitHub token with contents:write permission on portfolio-content repo.
	GitHubToken string

	// Owner/repo of the portfolio-content repository, e.g. "you/portfolio-content".
	ContentRepoOwner  string
	ContentRepoName   string
	ContentRepoBranch string

	// PortfolioURL is shown in the sidebar as an "↗ View portfolio" link.
	// Optional — leave blank to hide the link.
	PortfolioURL string
}

func Load() (*Config, error) {
	cfg := &Config{
		Port:              getEnv("PORT", "8080"),
		Env:               getEnv("ENV", "development"),
		AdminSecret:       os.Getenv("ADMIN_SECRET"),
		GitHubToken:       os.Getenv("GITHUB_PORTFOLIO_CONTENT_READ_TOKEN"),
		ContentRepoOwner:  os.Getenv("CONTENT_REPO_OWNER"),
		ContentRepoName:   os.Getenv("CONTENT_REPO_NAME"),
		ContentRepoBranch: getEnv("CONTENT_REPO_BRANCH", "main"),
		PortfolioURL:      os.Getenv("PORTFOLIO_URL"),
	}

	var errs []error
	if cfg.AdminSecret == "" {
		errs = append(errs, errors.New("ADMIN_SECRET is required"))
	}
	if cfg.GitHubToken == "" {
		errs = append(errs, errors.New("GITHUB_PORTFOLIO_CONTENT_READ_TOKEN is required"))
	}
	if cfg.ContentRepoOwner == "" {
		errs = append(errs, errors.New("CONTENT_REPO_OWNER is required"))
	}
	if cfg.ContentRepoName == "" {
		errs = append(errs, errors.New("CONTENT_REPO_NAME is required"))
	}
	if len(errs) > 0 {
		return nil, errors.Join(errs...)
	}
	return cfg, nil
}

func getEnv(key, fallback string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return fallback
}
