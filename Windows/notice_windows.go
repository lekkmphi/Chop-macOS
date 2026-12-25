package main

import (
	"runtime"
	"sync"
	"sync/atomic"
	"syscall"
	"unsafe"

	"github.com/lxn/win"
	"golang.org/x/sys/windows"
)

var noticeClass = syscall.StringToUTF16Ptr("ChopOCRNotice")
var registerNotice sync.Once
var currentNotice atomic.Uintptr
var noticeGDI = windows.NewLazySystemDLL("gdi32.dll")

func noticeProc(h win.HWND, msg uint32, wp, lp uintptr) uintptr {
	if msg != win.WM_PAINT {
		return win.DefWindowProc(h, msg, wp, lp)
	}
	var paint win.PAINTSTRUCT
	dc := win.BeginPaint(h, &paint)
	defer win.EndPaint(h, &paint)
	var rect win.RECT
	win.GetClientRect(h, &rect)
	var text [128]uint16
	user.NewProc("GetWindowTextW").Call(uintptr(h), uintptr(unsafe.Pointer(&text[0])), uintptr(len(text)))
	font := win.LOGFONT{LfHeight: -rect.Bottom / 3, LfWeight: 600}
	copy(font.LfFaceName[:], syscall.StringToUTF16("Segoe UI"))
	f := win.CreateFontIndirect(&font)
	old := win.SelectObject(dc, win.HGDIOBJ(f))
	win.SetBkMode(dc, win.TRANSPARENT)
	win.SetTextColor(dc, 0xffffff)
	win.DrawTextEx(dc, &text[0], -1, &rect, win.DT_SINGLELINE|win.DT_CENTER|win.DT_VCENTER|win.DT_NOPREFIX, nil)
	win.SelectObject(dc, old)
	win.DeleteObject(win.HGDIOBJ(f))
	return 0
}

func (a *App) dismissNotice() {
	if h := currentNotice.Swap(0); h != 0 {
		win.PostMessage(win.HWND(h), win.WM_CLOSE, 0, 0)
	}
}

// Keep the WebView hidden and leave keyboard focus with the destination app.
func (a *App) OCRNotice(message string) {
	go showNotice(message)
}

func showNotice(message string) {
	runtime.LockOSThread()
	defer runtime.UnlockOSThread()
	instance := win.GetModuleHandle(nil)
	registerNotice.Do(func() {
		brush, _, _ := noticeGDI.NewProc("CreateSolidBrush").Call(0x443f10)
		wc := win.WNDCLASSEX{LpfnWndProc: syscall.NewCallback(noticeProc), HInstance: instance, HbrBackground: win.HBRUSH(brush), LpszClassName: noticeClass}
		wc.CbSize = uint32(unsafe.Sizeof(wc))
		win.RegisterClassEx(&wc)
	})
	var p win.POINT
	win.GetCursorPos(&p)
	label, err := syscall.UTF16PtrFromString(message)
	if err != nil {
		return
	}
	h := win.CreateWindowEx(win.WS_EX_TOPMOST|win.WS_EX_TOOLWINDOW|win.WS_EX_NOACTIVATE|win.WS_EX_LAYERED|win.WS_EX_TRANSPARENT, noticeClass, label, win.WS_POPUP, p.X, p.Y, 1, 1, 0, 0, instance, nil)
	if h == 0 {
		return
	}
	defer win.DestroyWindow(h)
	var mi win.MONITORINFO
	mi.CbSize = uint32(unsafe.Sizeof(mi))
	if !win.GetMonitorInfo(win.MonitorFromWindow(h, win.MONITOR_DEFAULTTONEAREST), &mi) {
		return
	}
	dpi := int32(win.GetDpiForWindow(h))
	if dpi == 0 {
		dpi = 96
	}
	px := func(n int32) int32 { return n * dpi / 96 }
	r := mi.RcWork
	w, height := px(320), px(46)
	if message == "Đã sao chép" || message == "Copied" {
		w = px(166)
	}
	win.SetWindowPos(h, win.HWND_TOPMOST, r.Right-w-px(20), r.Bottom-height-px(20), w, height, win.SWP_NOACTIVATE)
	region, _, _ := noticeGDI.NewProc("CreateRoundRectRgn").Call(0, 0, uintptr(w+1), uintptr(height+1), uintptr(height), uintptr(height))
	if region != 0 {
		if ok, _, _ := user.NewProc("SetWindowRgn").Call(uintptr(h), region, 1); ok == 0 {
			win.DeleteObject(win.HGDIOBJ(region))
		}
	}
	user.NewProc("SetLayeredWindowAttributes").Call(uintptr(h), 0, 245, 2)
	if win.SetTimer(h, 1, 1600, 0) == 0 {
		return
	}
	if prev := currentNotice.Swap(uintptr(h)); prev != 0 {
		win.PostMessage(win.HWND(prev), win.WM_CLOSE, 0, 0)
	}
	defer currentNotice.CompareAndSwap(uintptr(h), 0)
	win.ShowWindow(h, win.SW_SHOWNOACTIVATE)
	var m win.MSG
	for win.GetMessage(&m, h, 0, 0) > 0 {
		if m.Message == win.WM_TIMER || m.Message == win.WM_CLOSE {
			return
		}
		win.DispatchMessage(&m)
	}
}
