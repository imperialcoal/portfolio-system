// Package github provides a client for reading and writing JSON content
// to the portfolio-content repository via the GitHub Contents API.
package github

import (
	"bytes"
	"context"
	"encoding/base64"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"time"
)

const githubAPIBase = "https://api.github.com"

type Client struct {
	token      string
	owner      string
	repo       string
	branch     string
	httpClient *http.Client
}

func NewClient(token, owner, repo, branch string) *Client {
	return &Client{
		token:  token,
		owner:  owner,
		repo:   repo,
		branch: branch,
		httpClient: &http.Client{
			Timeout: 15 * time.Second,
		},
	}
}

// ─── Types ───────────────────────────────────────────────────────────────────

type fileContent struct {
	SHA     string `json:"sha"`
	Content string `json:"content"`    // base64-encoded
	Name    string `json:"name"`
	Path    string `json:"path"`
}

type commitRequest struct {
	Message string        `json:"message"`
	Content string        `json:"content"` // base64-encoded
	SHA     string        `json:"sha,omitempty"`
	Branch  string        `json:"branch"`
	Author  *commitAuthor `json:"author,omitempty"`
}

type commitAuthor struct {
	Name  string `json:"name"`
	Email string `json:"email"`
}

type commitResponse struct {
	Content fileContent `json:"content"`
	Commit  struct {
		SHA string `json:"sha"`
	} `json:"commit"`
}

type deleteRequest struct {
	Message string        `json:"message"`
	SHA     string        `json:"sha"`
	Branch  string        `json:"branch"`
	Author  *commitAuthor `json:"author,omitempty"`
}

// ─── Public API ──────────────────────────────────────────────────────────────

// GetFile fetches and decodes a file from the content repo.
// Returns (nil, nil) if the file does not exist.
func (c *Client) GetFile(ctx context.Context, path string) ([]byte, string, error) {
	url := fmt.Sprintf("%s/repos/%s/%s/contents/%s?ref=%s", githubAPIBase, c.owner, c.repo, path, c.branch)
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, url, nil)
	if err != nil {
		return nil, "", err
	}
	c.setHeaders(req)

	resp, err := c.httpClient.Do(req)
	if err != nil {
		return nil, "", err
	}
	defer resp.Body.Close()

	if resp.StatusCode == http.StatusNotFound {
		return nil, "", nil
	}
	if resp.StatusCode != http.StatusOK {
		body, _ := io.ReadAll(resp.Body)
		return nil, "", fmt.Errorf("github API error %d: %s", resp.StatusCode, string(body))
	}

	var fc fileContent
	if err := json.NewDecoder(resp.Body).Decode(&fc); err != nil {
		return nil, "", err
	}

	content, err := base64.StdEncoding.DecodeString(
		// GitHub wraps base64 with newlines
		replaceNewlines(fc.Content),
	)
	if err != nil {
		return nil, "", fmt.Errorf("decoding file content: %w", err)
	}

	return content, fc.SHA, nil
}

// UpsertFile creates or updates a file in the content repo.
// sha should be empty when creating a new file.
func (c *Client) UpsertFile(ctx context.Context, path, message string, content []byte, sha string) (string, error) {
	url := fmt.Sprintf("%s/repos/%s/%s/contents/%s", githubAPIBase, c.owner, c.repo, path)

	payload := commitRequest{
		Message: message,
		Content: base64.StdEncoding.EncodeToString(content),
		Branch:  c.branch,
		Author: &commitAuthor{
			Name:  "Portfolio Builder",
			Email: "builder@portfolio.local",
		},
	}
	if sha != "" {
		payload.SHA = sha
	}

	body, err := json.Marshal(payload)
	if err != nil {
		return "", err
	}

	req, err := http.NewRequestWithContext(ctx, http.MethodPut, url, bytes.NewReader(body))
	if err != nil {
		return "", err
	}
	c.setHeaders(req)

	resp, err := c.httpClient.Do(req)
	if err != nil {
		return "", err
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK && resp.StatusCode != http.StatusCreated {
		b, _ := io.ReadAll(resp.Body)
		return "", fmt.Errorf("github API error %d: %s", resp.StatusCode, string(b))
	}

	var cr commitResponse
	if err := json.NewDecoder(resp.Body).Decode(&cr); err != nil {
		return "", err
	}

	return cr.Commit.SHA, nil
}

// DeleteFile deletes a file from the content repo.
func (c *Client) DeleteFile(ctx context.Context, path, message, sha string) error {
	url := fmt.Sprintf("%s/repos/%s/%s/contents/%s", githubAPIBase, c.owner, c.repo, path)

	payload := deleteRequest{
		Message: message,
		SHA:     sha,
		Branch:  c.branch,
		Author: &commitAuthor{
			Name:  "Portfolio Builder",
			Email: "builder@portfolio.local",
		},
	}

	body, err := json.Marshal(payload)
	if err != nil {
		return err
	}

	req, err := http.NewRequestWithContext(ctx, http.MethodDelete, url, bytes.NewReader(body))
	if err != nil {
		return err
	}
	c.setHeaders(req)

	resp, err := c.httpClient.Do(req)
	if err != nil {
		return err
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		b, _ := io.ReadAll(resp.Body)
		return fmt.Errorf("github API error %d: %s", resp.StatusCode, string(b))
	}
	return nil
}

// ─── Helpers ─────────────────────────────────────────────────────────────────

func (c *Client) setHeaders(req *http.Request) {
	req.Header.Set("Authorization", "Bearer "+c.token)
	req.Header.Set("Accept", "application/vnd.github+json")
	req.Header.Set("X-GitHub-Api-Version", "2022-11-28")
	req.Header.Set("Content-Type", "application/json")
}

func replaceNewlines(s string) string {
	result := make([]byte, 0, len(s))
	for i := 0; i < len(s); i++ {
		if s[i] != '\n' {
			result = append(result, s[i])
		}
	}
	return string(result)
}
