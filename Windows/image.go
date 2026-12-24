package main

import (
	"bytes"
	"encoding/base64"
	"errors"
	"image"
	"image/draw"
	_ "image/jpeg"
	"image/png"
	"strings"
)

func validSize(w, h int) bool { return w > 0 && h > 0 && w <= 60000000/h }
func normalize(src image.Image) *image.RGBA {
	dst := image.NewRGBA(image.Rectangle{Max: src.Bounds().Size()})
	draw.Draw(dst, dst.Rect, src, src.Bounds().Min, draw.Src)
	return dst
}
func bottomUp(img *image.RGBA, top bool) []byte {
	w, h := img.Rect.Dx(), img.Rect.Dy()
	dst := make([]byte, w*h*4)
	for y := 0; y < h; y++ {
		row := h - 1 - y
		if top {
			row = y
		}
		for x := 0; x < w; x++ {
			i := y*img.Stride + x*4
			j := (row*w + x) * 4
			dst[j], dst[j+1], dst[j+2], dst[j+3] = img.Pix[i+2], img.Pix[i+1], img.Pix[i], 255
		}
	}
	return dst
}
func toPNG(src image.Image) string {
	var out bytes.Buffer
	encoder := png.Encoder{CompressionLevel: png.BestSpeed}
	if encoder.Encode(&out, src) != nil {
		return ""
	}
	return "data:image/png;base64," + base64.StdEncoding.EncodeToString(out.Bytes())
}
func decode(data string) (image.Image, error) {
	_, raw, ok := strings.Cut(data, ",")
	if !ok {
		return nil, errors.New("Invalid image")
	}
	b, err := base64.StdEncoding.DecodeString(raw)
	if err != nil {
		return nil, err
	}
	return fromBytes(b)
}
func fromBytes(b []byte) (image.Image, error) {
	conf, _, err := image.DecodeConfig(bytes.NewReader(b))
	if err != nil || !validSize(conf.Width, conf.Height) {
		return nil, errors.New("Invalid image or over 60 MP")
	}
	src, _, err := image.Decode(bytes.NewReader(b))
	return src, err
}
func shift(a, b *image.RGBA) int {
	if a.Rect != b.Rect {
		return -1
	}
	w, h := a.Rect.Dx(), a.Rect.Dy()
	score := func(d int) int {
		sum, n := 0, 0
		edge := (h - d) / 10
		for y := edge; y < h-d-edge; y += max(1, (h-d)/40) {
			for x := w / 12; x < w-w/12; x += max(1, w/31) {
				for c := 0; c < 3; c++ {
					diff := int(a.Pix[(y+d)*a.Stride+x*4+c]) - int(b.Pix[y*b.Stride+x*4+c])
					sum += max(diff, -diff)
					n++
				}
			}
		}
		return sum * 100 / max(n, 1)
	}
	best, d := score(0), 0
	if best < 30 {
		return 0
	}
	for i := 1; i <= h*2/3; i++ {
		if s := score(i); s < best {
			best, d = s, i
		}
		if best == 0 {
			break
		}
	}
	if best > 350 || d == 0 {
		return -1
	}
	return d
}
func appendRows(above, below *image.RGBA, n int) *image.RGBA {
	dst := image.NewRGBA(image.Rect(0, 0, above.Rect.Dx(), above.Rect.Dy()+n))
	draw.Draw(dst, above.Rect, above, image.Point{}, draw.Src)
	draw.Draw(dst, image.Rect(0, above.Rect.Dy(), dst.Rect.Dx(), dst.Rect.Dy()), below, image.Pt(0, below.Rect.Dy()-n), draw.Src)
	return dst
}
