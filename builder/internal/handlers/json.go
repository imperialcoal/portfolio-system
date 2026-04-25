package handlers

import "encoding/json"

// unmarshalJSON wraps json.Unmarshal with a cleaner call site.
func unmarshalJSON(data []byte, v any) error {
	return json.Unmarshal(data, v)
}

// marshalIndentJSON serialises v to pretty-printed JSON.
// Returns (nil, err) on failure — callers must check err before writing to GitHub.
func marshalIndentJSON(v any) ([]byte, error) {
	return json.MarshalIndent(v, "", "  ")
}
