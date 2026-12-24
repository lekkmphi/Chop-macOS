package main

import (
	"errors"
	"fmt"
	"image"
	"runtime"
	"syscall"
	"time"
	"unsafe"

	"github.com/kbinani/screenshot"
	"github.com/lxn/win"
	"golang.design/x/hotkey"
	"golang.org/x/sys/windows"
)

var gdi = windows.NewLazySystemDLL("gdi32.dll").NewProc("SetDIBitsToDevice")
var user = windows.NewLazySystemDLL("user32.dll")
var checkKey = user.NewProc("GetAsyncKeyState")
var cursorClass = syscall.StringToUTF16Ptr("ChopSelection")
var callback = syscall.NewCallback(pickerProc)
var overlay *selection

type selection struct {
	frame                    image.Rectangle
	dib                      []byte
	start, end               image.Point
	dragging, accepted, done bool
}

func pickerProc(h win.HWND, msg uint32, wp, lp uintptr) uintptr {
	s := overlay
	if s == nil {
		return win.DefWindowProc(h, msg, wp, lp)
	}
	point := image.Pt(int(int16(lp)), int(int16(lp>>16)))
	switch msg {
	case win.WM_PAINT:
		var paint win.PAINTSTRUCT
		dc := win.BeginPaint(h, &paint)
		w, height := s.frame.Dx(), s.frame.Dy()
		var hdr win.BITMAPINFOHEADER
		hdr.BiSize = uint32(unsafe.Sizeof(hdr))
		hdr.BiWidth = int32(w)
		hdr.BiHeight = -int32(height)
		hdr.BiPlanes = 1
		hdr.BiBitCount = 32
		gdi.Call(uintptr(dc), 0, 0, uintptr(w), uintptr(height), 0, 0, 0, uintptr(height), uintptr(unsafe.Pointer(&s.dib[0])), uintptr(unsafe.Pointer(&hdr)), 0)
		text := "Kéo chọn / Drag to capture · Esc"
		if s.dragging {
			rect := image.Rectangle{Min: s.start, Max: s.end}.Canon()
			r := win.RECT{Left: int32(rect.Min.X), Top: int32(rect.Min.Y), Right: int32(rect.Max.X), Bottom: int32(rect.Max.Y)}
			win.DrawFocusRect(dc, &r)
			text = fmt.Sprintf("  %d × %d px   /   Esc  ", rect.Dx(), rect.Dy())
		}
		win.SetTextColor(dc, 0xffffff)
		win.SetBkColor(dc, 0x524312)
		rr := win.RECT{Left: int32(w/2 - 180), Top: 18, Right: int32(w/2 + 180), Bottom: 53}
		win.DrawTextEx(dc, syscall.StringToUTF16Ptr(text), -1, &rr, win.DT_CENTER|win.DT_SINGLELINE, nil)
		win.EndPaint(h, &paint)
		return 0
	case win.WM_LBUTTONDOWN:
		s.start = point
		s.end = point
		s.dragging = true
		win.SetCapture(h)
		return 0
	case win.WM_MOUSEMOVE:
		if s.dragging {
			s.end = point
			win.InvalidateRect(h, nil, false)
		}
		return 0
	case win.WM_LBUTTONUP:
		if s.dragging {
			s.end = point
			s.accepted = true
			s.done = true
			win.ReleaseCapture()
		}
		return 0
	case win.WM_KEYDOWN:
		if wp == win.VK_ESCAPE {
			s.done = true
		}
		return 0
	case win.WM_KILLFOCUS, win.WM_RBUTTONDOWN, win.WM_CLOSE:
		s.done = true
		return 0
	}
	return win.DefWindowProc(h, msg, wp, lp)
}
func selectArea(frame image.Rectangle, img *image.RGBA) (image.Rectangle, error) {
	runtime.LockOSThread()
	defer runtime.UnlockOSThread()
	wc := win.WNDCLASSEX{LpfnWndProc: callback, HInstance: win.GetModuleHandle(nil), HCursor: win.LoadCursor(0, win.MAKEINTRESOURCE(win.IDC_CROSS)), LpszClassName: cursorClass}
	wc.CbSize = uint32(unsafe.Sizeof(wc))
	win.RegisterClassEx(&wc)
	s := &selection{frame: frame, dib: bottomUp(img, true)}
	overlay = s
	defer func() { overlay = nil }()
	h := win.CreateWindowEx(win.WS_EX_TOPMOST|win.WS_EX_TOOLWINDOW, cursorClass, nil, win.WS_POPUP, int32(frame.Min.X), int32(frame.Min.Y), int32(frame.Dx()), int32(frame.Dy()), 0, 0, wc.HInstance, nil)
	if h == 0 {
		return image.Rectangle{}, errors.New("Selection unavailable")
	}
	defer win.DestroyWindow(h)
	win.ShowWindow(h, win.SW_SHOW)
	win.SetForegroundWindow(h)
	win.SetFocus(h)
	var m win.MSG
	for !s.done && win.GetMessage(&m, 0, 0, 0) > 0 {
		win.TranslateMessage(&m)
		win.DispatchMessage(&m)
	}
	if !s.accepted {
		return image.Rectangle{}, nil
	}
	return image.Rectangle{Min: s.start, Max: s.end}.Canon().Add(frame.Min).Intersect(frame), nil
}
func (a *App) take(mode string) (image.Image, error) {
	var p win.POINT
	win.GetCursorPos(&p)
	monitor := screenshot.GetDisplayBounds(0)
	for i := 0; i < screenshot.NumActiveDisplays(); i++ {
		r := screenshot.GetDisplayBounds(i)
		if image.Pt(int(p.X), int(p.Y)).In(r) {
			monitor = r
			break
		}
	}
	r := monitor
	if mode == "window" {
		var rect win.RECT
		if !win.GetWindowRect(win.GetForegroundWindow(), &rect) {
			return nil, errors.New("No active window")
		}
		// The focused window can be on a different display from the pointer.
		x, y := win.GetSystemMetrics(win.SM_XVIRTUALSCREEN), win.GetSystemMetrics(win.SM_YVIRTUALSCREEN)
		desktop := image.Rect(int(x), int(y), int(x+win.GetSystemMetrics(win.SM_CXVIRTUALSCREEN)), int(y+win.GetSystemMetrics(win.SM_CYVIRTUALSCREEN)))
		r = image.Rect(int(rect.Left), int(rect.Top), int(rect.Right), int(rect.Bottom)).Intersect(desktop)
	}
	if mode == "repeat" && !a.prev.Empty() {
		r = a.prev
	}
	if !validSize(r.Dx(), r.Dy()) {
		return nil, errors.New("Invalid screen bounds")
	}
	img, err := screenshot.CaptureRect(r)
	if err != nil {
		return nil, err
	}
	if mode == "screen" || mode == "delay" || mode == "window" || mode == "repeat" && !a.prev.Empty() {
		return img, nil
	}
	rect, err := selectArea(r, img)
	if err != nil || rect.Dx() < 2 || rect.Dy() < 2 {
		return nil, err
	}
	a.prev = rect
	selection := img.SubImage(rect.Sub(r.Min)).(*image.RGBA)
	if mode != "scroll" {
		return selection, nil
	}
	if rect.Dx() < 80 || rect.Dy() < 80 {
		return nil, errors.New("Minimum scrolling area: 80 × 80 px")
	}
	a.stop.Store(false)
	a.scrolling.Store(true)
	defer a.scrolling.Store(false)
	// Listen between frames as well, so a short Esc press stops scrolling.
	var escape <-chan hotkey.Event
	escKey := hotkey.New(nil, hotkey.KeyEscape)
	if escKey.Register() == nil {
		defer escKey.Unregister()
		escape = escKey.Keydown()
	}
	result := normalize(selection)
	previous := result
	// WindowFromPoint takes a POINT by value, packed into one word on amd64.
	px, py := (rect.Min.X+rect.Max.X)/2, (rect.Min.Y+rect.Max.Y)/2
	point := uintptr(uint32(px)) | uintptr(uint32(py))<<32
	targetAt := func() uintptr { hwnd, _, _ := user.NewProc("WindowFromPoint").Call(point); return hwnd }
	target := targetAt()
	wheel := uintptr(uint16(65536-120)) << 16
	location := uintptr(uint16(px)) | uintptr(uint16(py))<<16
	idle := 0
	automatic := a.autoScroll.Load()
	if automatic && target == 0 {
		return result, nil
	}
	for n := 0; n < 180; n++ {
		if a.stop.Load() {
			break
		}
		if automatic {
			if targetAt() != target {
				break
			}
			win.PostMessage(win.HWND(target), win.WM_MOUSEWHEEL, wheel, location)
		}
		select {
		case <-escape:
			return result, nil
		case <-time.After(450 * time.Millisecond):
		}
		esc, _, _ := checkKey.Call(win.VK_ESCAPE)
		if a.stop.Load() || esc&0x8000 != 0 {
			break
		}
		next, err := screenshot.CaptureRect(rect)
		if err != nil {
			break
		}
		d := shift(previous, next)
		if d <= 0 {
			idle++
			if automatic && (idle >= 3 || d < 0) {
				break
			}
			continue
		}
		idle = 0
		if !validSize(result.Rect.Dx(), result.Rect.Dy()+d) {
			break
		}
		result = appendRows(result, next, d)
		previous = next
	}
	return result, nil
}
