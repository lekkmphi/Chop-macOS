package main

import (
	"image"
	"image/color"
	"testing"
)

func TestStitch(t *testing.T) {
	src := image.NewRGBA(image.Rect(0, 0, 320, 400))
	for y := 0; y < 400; y++ {
		for x := 0; x < 320; x++ {
			src.SetRGBA(x, y, color.RGBA{uint8(x + y), uint8(y * 17), uint8(y / 2), 255})
		}
	}
	a := normalize(src.SubImage(image.Rect(0, 0, 320, 300)))
	b := normalize(src.SubImage(image.Rect(0, 100, 320, 400)))
	if shift(a, a) != 0 || shift(a, b) != 100 {
		t.Fatal("alignment")
	}
	joined := appendRows(a, b, 100)
	if !joined.Rect.Eq(src.Rect) || string(joined.Pix) != string(src.Pix) {
		t.Fatal("mismatched pixels")
	}
}
func TestImageFormats(t *testing.T) {
	src := image.NewRGBA(image.Rect(0, 0, 1, 2))
	src.SetRGBA(0, 0, color.RGBA{255, 0, 0, 255})
	src.SetRGBA(0, 1, color.RGBA{0, 0, 255, 255})
	decoded, err := decode(toPNG(src))
	if err != nil || string(normalize(decoded).Pix) != string(src.Pix) {
		t.Fatal("PNG roundtrip")
	}
	if bottomUp(src, false)[0] != 255 || bottomUp(src, true)[2] != 255 {
		t.Fatal("DIB orientation")
	}
	if validSize(10000, 6001) || validSize(0, 100) || !validSize(6000, 10000) {
		t.Fatal("pixel limit")
	}
}
