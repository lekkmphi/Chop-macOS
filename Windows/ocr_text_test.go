package main

import "testing"

func TestOCRVietnamese(t *testing.T) {
	for _, tc := range []struct {
		name, input, want string
	}{
		{"Vietnamese", "Tiếng Việt · Lê Kim Phi", "Tiếng Việt · Lê Kim Phi"},
		{"combining marks", "Tie\u0302\u0301ng Vie\u0323\u0302t", "Tiếng Việt"},
		{"multiline", "\ufeffĐường số 1\nThành phố Hồ Chí Minh\r\nGiá 25.000 ₫", "Đường số 1\r\nThành phố Hồ Chí Minh\r\nGiá 25.000 ₫"},
		{"extended", "Chớp 📸 · 日本語 · café", "Chớp 📸 · 日本語 · café"},
		{"empty", " \r\n", ""},
	} {
		t.Run(tc.name, func(t *testing.T) {
			got, err := normalizeOCRText(tc.input)
			if err != nil || got != tc.want {
				t.Fatalf("got %q (%v), want %q", got, err, tc.want)
			}
		})
	}
}

func TestOCRRejectDamagedText(t *testing.T) {
	for _, data := range []string{"L\xea Kim Phi", "Lê\x00 Kim Phi", "Ti\ufffdng Vi\ufffdt"} {
		if text, err := normalizeOCRText(data); err == nil || text != "" {
			t.Errorf("damaged text would reach clipboard: %q", text)
		}
	}
}
