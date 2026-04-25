# ── Build stage ───────────────────────────────────────────────────────────────
FROM golang:1.22-alpine AS builder

WORKDIR /app

# curl needed to fetch HTMX at build time
RUN apk add --no-cache curl ca-certificates

# Install Go deps first (layer cache)
COPY go.mod go.sum ./
RUN go mod download

# Fetch HTMX into static/ — keeps it out of source control but baked into image
ARG HTMX_VERSION=1.9.12
RUN curl -sL "https://unpkg.com/htmx.org@${HTMX_VERSION}/dist/htmx.min.js" \
      -o /tmp/htmx.min.js

# Copy source
COPY . .

# Place downloaded HTMX (overwrites the placeholder committed to git)
RUN cp /tmp/htmx.min.js static/htmx.min.js

# Build a statically linked binary.
# Templates and static files are embedded via //go:embed directives.
RUN CGO_ENABLED=0 GOOS=linux GOARCH=amd64 \
    go build -ldflags="-w -s" -o /portfolio-builder .

# ── Runtime stage ─────────────────────────────────────────────────────────────
FROM scratch

# CA certs needed for outbound HTTPS to GitHub API
COPY --from=builder /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/
COPY --from=builder /portfolio-builder /portfolio-builder

# Railway injects PORT at runtime
EXPOSE 8080

ENTRYPOINT ["/portfolio-builder"]
