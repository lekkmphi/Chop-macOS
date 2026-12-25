package main

import (
	"bytes"
	"context"
	"encoding/binary"
	"errors"
	"fmt"
	"image"
	"image/jpeg"
	"image/png"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"strings"
	"syscall"
	"time"
	"unsafe"

	"github.com/go-pdf/fpdf"
	"github.com/lxn/win"
	"github.com/makiuchi-d/gozxing"
	"github.com/makiuchi-d/gozxing/qrcode"
	wr "github.com/wailsapp/wails/v2/pkg/runtime"
)

func (a *App) Open() (string, error) {
	path, err := wr.OpenFileDialog(a.ctx, wr.OpenDialogOptions{Filters: []wr.FileFilter{{DisplayName: "PNG, JPEG", Pattern: "*.png;*.jpg;*.jpeg"}}})
	if err != nil || path == "" {
		return "", err
	}
	info, err := os.Stat(path)
	if err != nil || info.Size() > 256<<20 {
		return "", errors.New("File unavailable or too large")
	}
	data, err := os.ReadFile(path)
	if err != nil {
		return "", err
	}
	img, err := fromBytes(data)
	if err != nil {
		return "", err
	}
	return toPNG(img), nil
}
func (a *App) Save(data, ext string) (bool, error) {
	if ext != "png" && ext != "jpg" && ext != "pdf" {
		return false, errors.New("Unsupported format")
	}
	img, err := decode(data)
	if err != nil {
		return false, err
	}
	path, err := wr.SaveFileDialog(a.ctx, wr.SaveDialogOptions{DefaultFilename: time.Now().Format("Chop-20060102-150405.") + ext, Filters: []wr.FileFilter{{DisplayName: strings.ToUpper(ext), Pattern: "*." + ext}}})
	if path == "" || err != nil {
		return false, err
	}
	if !strings.EqualFold(filepath.Ext(path), "."+ext) {
		path += "." + ext
		if _, err := os.Stat(path); err == nil {
			return false, errors.New("File exists. Choose another name.")
		}
	}
	var buf bytes.Buffer
	switch ext {
	case "png":
		err = png.Encode(&buf, img)
	case "jpg":
		err = jpeg.Encode(&buf, img, &jpeg.Options{Quality: 95})
	case "pdf":
		var src bytes.Buffer
		if err = png.Encode(&src, img); err != nil {
			return false, err
		}
		size := img.Bounds().Size()
		scale := min(0.75, 14000/float64(max(size.X, size.Y)))
		w, h := float64(size.X)*scale, float64(size.Y)*scale
		pdf := fpdf.NewCustom(&fpdf.InitType{UnitStr: "pt", Size: fpdf.SizeType{Wd: w, Ht: h}})
		pdf.AddPage()
		pdf.SetAutoPageBreak(false, 0)
		opts := fpdf.ImageOptions{ImageType: "PNG"}
		pdf.RegisterImageOptionsReader("image", opts, &src)
		pdf.ImageOptions("image", 0, 0, w, h, false, opts, 0, "")
		err = pdf.Output(&buf)
	}
	if err != nil {
		return false, err
	}
	err = os.WriteFile(path, buf.Bytes(), 0600)
	return err == nil, err
}
func (a *App) Copy(data string) error {
	img, err := decode(data)
	if err != nil {
		return err
	}
	pixels := normalize(img)
	w, h := pixels.Rect.Dx(), pixels.Rect.Dy()
	runtime.LockOSThread()
	defer runtime.UnlockOSThread()
	mem := win.GlobalAlloc(win.GMEM_MOVEABLE, uintptr(40+w*h*4))
	if mem == 0 {
		return errors.New("Out of memory")
	}
	defer func() {
		if mem != 0 {
			win.GlobalFree(mem)
		}
	}()
	ptr := win.GlobalLock(mem)
	if ptr == nil {
		return errors.New("Clipboard unavailable")
	}
	target := unsafe.Slice((*byte)(ptr), 40+w*h*4)
	clear(target[:40])
	binary.LittleEndian.PutUint32(target, 40)
	binary.LittleEndian.PutUint32(target[4:], uint32(w))
	binary.LittleEndian.PutUint32(target[8:], uint32(h))
	target[12] = 1
	target[14] = 32
	copy(target[40:], bottomUp(pixels, false))
	win.GlobalUnlock(mem)
	// A real owner HWND is required after EmptyClipboard.
	owner := win.CreateWindowEx(0, syscall.StringToUTF16Ptr("STATIC"), nil, 0, 0, 0, 0, 0, 0, 0, 0, nil)
	if owner == 0 {
		return errors.New("Clipboard owner unavailable")
	}
	defer win.DestroyWindow(owner)
	for i := 0; i < 10; i++ {
		if win.OpenClipboard(owner) {
			defer win.CloseClipboard()
			if !win.EmptyClipboard() || win.SetClipboardData(win.CF_DIB, win.HANDLE(mem)) == 0 {
				return errors.New("Copy failed")
			}
			mem = 0
			return nil
		}
		time.Sleep(25 * time.Millisecond)
	}
	return errors.New("Clipboard busy")
}
func (a *App) CopyText(s string) error {
	// Wails writes CF_UNICODETEXT. Reject embedded NUL before opening the clipboard.
	if strings.ContainsRune(s, 0) {
		return errors.New("Text contains a null character")
	}
	return wr.ClipboardSetText(a.ctx, s)
}
func readQR(img image.Image) string {
	bin, err := gozxing.NewBinaryBitmapFromImage(img)
	if err != nil {
		return ""
	}
	r, err := qrcode.NewQRCodeReader().Decode(bin, nil)
	if err != nil {
		return ""
	}
	return r.GetText()
}

// Only this fixed script is executed. Image paths are passed as environment data.
const recognizeScript = `
$ErrorActionPreference="Stop"
Add-Type -AssemblyName System.Runtime.WindowsRuntime
[Windows.Storage.StorageFile, Windows.Storage, ContentType=WindowsRuntime] | Out-Null
[Windows.Storage.Streams.IRandomAccessStream, Windows.Storage.Streams, ContentType=WindowsRuntime] | Out-Null
[Windows.Graphics.Imaging.BitmapDecoder, Windows.Graphics.Imaging, ContentType=WindowsRuntime] | Out-Null
[Windows.Graphics.Imaging.SoftwareBitmap, Windows.Graphics.Imaging, ContentType=WindowsRuntime] | Out-Null
[Windows.Media.Ocr.OcrEngine, Windows.Foundation, ContentType=WindowsRuntime] | Out-Null
[Windows.Media.Ocr.OcrResult, Windows.Foundation, ContentType=WindowsRuntime] | Out-Null
$method=([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.IsGenericMethod -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -like 'IAsyncOperation?1' } | Select-Object -First 1)
function Await-Result($operation,$type) {
 $task=$method.MakeGenericMethod($type).Invoke($null,@($operation))
 $task.Wait()
 $task.Result
}
$file=Await-Result ([Windows.Storage.StorageFile]::GetFileFromPathAsync($env:CHOP_IMAGE)) ([Windows.Storage.StorageFile])
$stream=Await-Result ($file.OpenAsync([Windows.Storage.FileAccessMode]::Read)) ([Windows.Storage.Streams.IRandomAccessStream])
$decoder=Await-Result ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($stream)) ([Windows.Graphics.Imaging.BitmapDecoder])
$bitmap=Await-Result ($decoder.GetSoftwareBitmapAsync()) ([Windows.Graphics.Imaging.SoftwareBitmap])
$reader=[Windows.Media.Ocr.OcrEngine]::TryCreateFromUserProfileLanguages()
$result=Await-Result ($reader.RecognizeAsync($bitmap)) ([Windows.Media.Ocr.OcrResult])
` + writeOCRText

// Write bytes directly so PowerShell cannot reformat lines or use a console code page.
const writeOCRText = `
$text = ($result.Lines | ForEach-Object { $_.Text }) -join [Environment]::NewLine
$bytes = [Text.UTF8Encoding]::new($false, $true).GetBytes($text)
$stdout = [Console]::OpenStandardOutput()
$stdout.Write($bytes, 0, $bytes.Length)
$stdout.Flush()
`

// Preserve QR content exactly. For Vietnamese, the UI runs the bundled model
// only if the image did not contain a QR code.
func (a *App) ReadAndCopy(data string, useWindowsOCR bool) (bool, error) {
	img, err := decode(data)
	if err != nil {
		return false, err
	}
	if txt := readQR(img); txt != "" {
		err = a.CopyText(txt)
		return err == nil, err
	}
	if !useWindowsOCR {
		return false, nil
	}
	out, err := a.windowsOCR(img)
	if err != nil {
		return false, err
	}
	return a.CopyOCRText(out)
}

func (a *App) CopyOCRText(raw string) (bool, error) {
	text, err := normalizeOCRText(raw)
	if err != nil || text == "" {
		return false, err
	}
	err = a.CopyText(text)
	return err == nil, err
}

func (a *App) windowsOCR(img image.Image) (string, error) {
	f, err := os.CreateTemp("", "Chop-*.png")
	if err != nil {
		return "", err
	}
	defer os.Remove(f.Name())
	err = png.Encode(f, img)
	f.Close()
	if err != nil {
		return "", err
	}
	ctx, cancel := context.WithTimeout(a.ctx, 30*time.Second)
	defer cancel()
	ps := filepath.Join(os.Getenv("SystemRoot"), "System32", "WindowsPowerShell", "v1.0", "powershell.exe")
	cmd := exec.CommandContext(ctx, ps, "-NoProfile", "-NonInteractive", "-Command", recognizeScript)
	cmd.SysProcAttr = &syscall.SysProcAttr{HideWindow: true}
	cmd.Env = append(os.Environ(), "CHOP_IMAGE="+f.Name())
	out, err := cmd.Output()
	if err != nil {
		return "", fmt.Errorf("Windows OCR unavailable. Check installed language packs.")
	}
	return string(out), nil
}
