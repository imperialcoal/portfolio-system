// Package main — embed declarations for templates and static assets.
// This file is part of the top-level builder module (same directory as go.mod).
// go:embed paths are relative to this file's directory (builder/), so
// internal/templates and static are valid descendants.
package main

import "embed"

//go:embed internal/templates
var TemplateFS embed.FS

//go:embed static
var StaticFS embed.FS
