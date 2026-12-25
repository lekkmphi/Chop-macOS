package main

import (
	"errors"
	"strings"
	"unicode/utf8"

	"golang.org/x/text/unicode/norm"
)

func normalizeOCRText(raw string) (string, error) {
	if !utf8.ValidString(raw) || strings.ContainsAny(raw, "\x00\uFFFD") {
		return "", errors.New("Invalid OCR text encoding")
	}
	text := strings.TrimSpace(strings.TrimPrefix(raw, "\uFEFF"))
	// Keep Vietnamese marks composed even in applications with limited shaping.
	text = norm.NFC.String(text)
	text = strings.ReplaceAll(text, "\r\n", "\n")
	text = strings.ReplaceAll(text, "\r", "\n")
	return strings.ReplaceAll(text, "\n", "\r\n"), nil
}
