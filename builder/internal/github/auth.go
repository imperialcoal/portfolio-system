// Package github provides GitHub App authentication for the portfolio builder.
//
// Auth flow:
//  1. Sign a JWT with the App's RSA private key (10-minute expiry)
//  2. Exchange the JWT for an installation access token via the GitHub API
//  3. Use the installation token as a Bearer token for all API calls
//  4. Cache the token in memory; refresh 5 minutes before expiry
//
// Installation tokens are valid for 1 hour. GitHub rate-limits JWT creation
// to 10 per minute per App, so caching is essential.
package github

import (
	"context"
	"crypto/rsa"
	"crypto/x509"
	"encoding/json"
	"encoding/pem"
	"fmt"
	"io"
	"net/http"
	"sync"
	"time"

	"github.com/golang-jwt/jwt/v5"
)

const (
	githubAPIBase = "https://api.github.com"

	// jwtExpiry is the lifetime of the JWT used to obtain an installation token.
	// GitHub enforces a maximum of 10 minutes.
	jwtExpiry = 9 * time.Minute

	// tokenRefreshBuffer is how far before expiry we proactively refresh.
	// Prevents using a token that expires mid-request.
	tokenRefreshBuffer = 5 * time.Minute
)

// tokenCache holds a cached installation token and its expiry time.
type tokenCache struct {
	mu        sync.Mutex
	token     string
	expiresAt time.Time
}

// TokenProvider mints and caches GitHub App installation tokens.
type TokenProvider struct {
	appID          string
	installationID string
	privateKey     *rsa.PrivateKey
	httpClient     *http.Client
	cache          tokenCache
}

// NewTokenProvider parses the PEM-encoded private key and returns a TokenProvider.
// Returns an error if the PEM content is invalid or not an RSA key.
func NewTokenProvider(appID, installationID, pemFile string) (*TokenProvider, error) {
	key, err := parseRSAKey(pemFile)
	if err != nil {
		return nil, fmt.Errorf("parsing GitHub App private key: %w", err)
	}
	return &TokenProvider{
		appID:          appID,
		installationID: installationID,
		privateKey:     key,
		httpClient:     &http.Client{Timeout: 15 * time.Second},
	}, nil
}

// Token returns a valid installation access token, refreshing if needed.
// Safe for concurrent use.
func (tp *TokenProvider) Token(ctx context.Context) (string, error) {
	tp.cache.mu.Lock()
	defer tp.cache.mu.Unlock()

	if tp.cache.token != "" && time.Now().Before(tp.cache.expiresAt.Add(-tokenRefreshBuffer)) {
		return tp.cache.token, nil
	}

	token, expiresAt, err := tp.mintInstallationToken(ctx)
	if err != nil {
		return "", err
	}

	tp.cache.token = token
	tp.cache.expiresAt = expiresAt
	return token, nil
}

// mintInstallationToken signs a JWT and exchanges it for an installation token.
func (tp *TokenProvider) mintInstallationToken(ctx context.Context) (string, time.Time, error) {
	jwt, err := tp.signJWT()
	if err != nil {
		return "", time.Time{}, fmt.Errorf("signing JWT: %w", err)
	}

	url := fmt.Sprintf("%s/app/installations/%s/access_tokens", githubAPIBase, tp.installationID)
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, url, nil)
	if err != nil {
		return "", time.Time{}, err
	}
	req.Header.Set("Authorization", "Bearer "+jwt)
	req.Header.Set("Accept", "application/vnd.github+json")
	req.Header.Set("X-GitHub-Api-Version", "2022-11-28")

	resp, err := tp.httpClient.Do(req)
	if err != nil {
		return "", time.Time{}, fmt.Errorf("requesting installation token: %w", err)
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusCreated {
		body, _ := io.ReadAll(resp.Body)
		return "", time.Time{}, fmt.Errorf("GitHub API %d: %s", resp.StatusCode, string(body))
	}

	var result struct {
		Token     string    `json:"token"`
		ExpiresAt time.Time `json:"expires_at"`
	}
	if err := json.NewDecoder(resp.Body).Decode(&result); err != nil {
		return "", time.Time{}, fmt.Errorf("decoding installation token response: %w", err)
	}

	return result.Token, result.ExpiresAt, nil
}

// signJWT creates a signed JWT for the GitHub App.
func (tp *TokenProvider) signJWT() (string, error) {
	now := time.Now()
	claims := jwt.RegisteredClaims{
		IssuedAt:  jwt.NewNumericDate(now.Add(-60 * time.Second)), // 60s clock skew buffer
		ExpiresAt: jwt.NewNumericDate(now.Add(jwtExpiry)),
		Issuer:    tp.appID,
	}
	token := jwt.NewWithClaims(jwt.SigningMethodRS256, claims)
	return token.SignedString(tp.privateKey)
}

// parseRSAKey parses a PEM-encoded RSA private key.
// Supports both PKCS#1 (-----BEGIN RSA PRIVATE KEY-----) and
// PKCS#8 (-----BEGIN PRIVATE KEY-----) formats, as GitHub may issue either.
func parseRSAKey(pemData string) (*rsa.PrivateKey, error) {
	block, _ := pem.Decode([]byte(pemData))
	if block == nil {
		return nil, fmt.Errorf("failed to decode PEM block — ensure the full key is provided including header/footer lines")
	}

	switch block.Type {
	case "RSA PRIVATE KEY":
		// PKCS#1 format — traditional RSA private key
		return x509.ParsePKCS1PrivateKey(block.Bytes)

	case "PRIVATE KEY":
		// PKCS#8 format — generic private key (GitHub sometimes issues this)
		key, err := x509.ParsePKCS8PrivateKey(block.Bytes)
		if err != nil {
			return nil, err
		}
		rsaKey, ok := key.(*rsa.PrivateKey)
		if !ok {
			return nil, fmt.Errorf("PKCS#8 key is not an RSA key")
		}
		return rsaKey, nil

	default:
		return nil, fmt.Errorf("unsupported PEM block type: %q (expected RSA PRIVATE KEY or PRIVATE KEY)", block.Type)
	}
}
