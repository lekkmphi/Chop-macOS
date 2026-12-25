package main

import (
	"context"
	"embed"
	"fmt"
	"image"
	"io/fs"
	"os"
	"path/filepath"
	"runtime"
	"strings"
	"sync"
	"sync/atomic"
	"time"

	"github.com/energye/systray"
	"github.com/wailsapp/wails/v2"
	"github.com/wailsapp/wails/v2/pkg/options"
	"github.com/wailsapp/wails/v2/pkg/options/assetserver"
	wr "github.com/wailsapp/wails/v2/pkg/runtime"
	"golang.design/x/hotkey"
	"golang.org/x/sys/windows/registry"
)

//go:embed ui/*
var assets embed.FS

//go:embed res/chop.ico
var icon []byte

type App struct {
	ctx        context.Context
	active     atomic.Bool
	stop       atomic.Bool
	scrolling  atomic.Bool
	autoScroll atomic.Bool
	ready      atomic.Bool
	prev       image.Rectangle
	keysMu     sync.Mutex
	keys       []*hotkey.Hotkey
	keyStop    chan struct{}
}

var modes = []string{"area", "screen", "window", "ocr", "scroll", "delay", "repeat"}

func (a *App) show()                      { wr.WindowShow(a.ctx); wr.WindowUnminimise(a.ctx) }
func (a *App) Hide()                      { wr.WindowHide(a.ctx) }
func (a *App) Quit()                      { wr.Quit(a.ctx) }
func (a *App) Pin(pin bool)               { wr.WindowSetAlwaysOnTop(a.ctx, pin) }
func (a *App) notify(event string, v any) { wr.EventsEmit(a.ctx, event, v) }
func (a *App) tray() {
	runtime.LockOSThread()
	defer runtime.UnlockOSThread()
	systray.Run(func() {
		systray.SetIcon(icon)
		systray.SetTooltip("Chớp")
		systray.SetOnClick(func(_ systray.IMenu) { a.show() })
		systray.SetOnRClick(func(m systray.IMenu) { m.ShowMenu() })
		systray.AddMenuItem("Chớp", "").Click(a.show)
		systray.AddSeparator()
		for i, name := range []string{"Chụp vùng · Area", "Toàn màn hình · Screen", "Cửa sổ · Window", "OCR / QR", "Chụp cuộn · Scroll", "5 s", "Chụp lại · Repeat"} {
			systray.AddMenuItem(name, "").Click(func() { go a.Capture(modes[i]) })
		}
		systray.AddMenuItem("Dừng cuộn · Stop scrolling", "").Click(func() { a.stop.Store(true) })
		systray.AddSeparator()
		systray.AddMenuItem("Giới thiệu Chớp · About Us", "").Click(func() {
			if !a.active.Load() {
				a.show()
				a.notify("about", nil)
			}
		})
		systray.AddMenuItem("Thoát · Quit", "").Click(a.Quit)
	}, func() {})
}
func (a *App) clearKeys() {
	if a.keyStop != nil {
		close(a.keyStop)
		a.keyStop = nil
	}
	for _, key := range a.keys {
		key.Unregister()
	}
	a.keys = nil
}
func (a *App) Shortcuts(bindings map[string]string) []string {
	a.keysMu.Lock()
	defer a.keysMu.Unlock()
	a.clearKeys()
	stop := make(chan struct{})
	a.keyStop = stop
	failed := []string{}
	for _, mode := range modes {
		combo := strings.Split(bindings[mode], "+")
		if len(combo) < 2 {
			continue
		}
		code := combo[len(combo)-1]
		if len(code) != 1 || !strings.Contains("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ", code) {
			failed = append(failed, mode)
			continue
		}
		var mods []hotkey.Modifier
		for _, part := range combo[:len(combo)-1] {
			switch part {
			case "Ctrl":
				mods = append(mods, hotkey.ModCtrl)
			case "Alt":
				mods = append(mods, hotkey.ModAlt)
			case "Shift":
				mods = append(mods, hotkey.ModShift)
			}
		}
		if len(mods) == 0 {
			continue
		}
		hk := hotkey.New(mods, hotkey.Key(code[0]))
		if err := hk.Register(); err != nil {
			failed = append(failed, mode)
			continue
		}
		a.keys = append(a.keys, hk)
		down, up := hk.Keydown(), hk.Keyup()
		go func() {
			for {
				select {
				case <-stop:
					return
				case _, ok := <-down:
					if !ok {
						return
					}
					go a.Capture(mode)
				case _, ok := <-up:
					if !ok {
						return
					}
				}
			}
		}()
	}
	return failed
}

const runPath = `Software\Microsoft\Windows\CurrentVersion\Run`

func (a *App) Startup() bool {
	k, err := registry.OpenKey(registry.CURRENT_USER, runPath, registry.QUERY_VALUE)
	if err != nil {
		return false
	}
	defer k.Close()
	value, _, _ := k.GetStringValue("Chop")
	exe, _ := os.Executable()
	return strings.EqualFold(value, fmt.Sprintf(`"%s" --tray`, exe))
}
func (a *App) SetStartup(on bool) error {
	exe, err := os.Executable()
	if err != nil {
		return err
	}
	k, _, err := registry.CreateKey(registry.CURRENT_USER, runPath, registry.SET_VALUE)
	if err != nil {
		return err
	}
	defer k.Close()
	if on {
		return k.SetStringValue("Chop", fmt.Sprintf(`"%s" --tray`, filepath.Clean(exe)))
	}
	if err = k.DeleteValue("Chop"); err == registry.ErrNotExist {
		return nil
	}
	return err
}
func (a *App) AutoScroll(on bool) { a.autoScroll.Store(on) }
func (a *App) Capture(mode string) {
	if !a.active.CompareAndSwap(false, true) {
		if mode == "scroll" && a.scrolling.Load() {
			a.stop.Store(true)
		}
		return
	}
	defer a.active.Store(false)
	a.dismissNotice()
	a.Hide()
	delay := 250 * time.Millisecond
	if mode == "delay" {
		delay = 5 * time.Second
	}
	time.Sleep(delay)
	img, err := a.take(mode)
	if err == nil && img == nil {
		return
	}
	if mode != "ocr" {
		a.show()
	} else if err != nil {
		a.notify("ocrProblem", nil)
		return
	}
	if err != nil {
		a.notify("problem", err.Error())
		return
	}
	if img == nil {
		return
	}
	a.notify("capture", map[string]any{"mode": mode, "data": toPNG(img)})
}
func main() {
	ui, err := fs.Sub(assets, "ui")
	if err != nil {
		panic(err)
	}
	app := &App{}
	err = wails.Run(&options.App{
		Title: "Chớp", Width: 860, Height: 566, MinWidth: 740, MinHeight: 520,
		AssetServer: &assetserver.Options{Assets: ui}, Bind: []interface{}{app},
		StartHidden: len(os.Args) > 1 && os.Args[1] == "--tray", HideWindowOnClose: true,
		SingleInstanceLock: &options.SingleInstanceLock{UniqueId: "f373a655-7803-42f0-b255-83a1b9d67157", OnSecondInstanceLaunch: func(options.SecondInstanceData) {
			if app.ready.Load() {
				app.show()
			}
		}},
		OnStartup: func(ctx context.Context) { app.ctx = ctx },
		OnDomReady: func(context.Context) {
			if app.ready.CompareAndSwap(false, true) {
				go app.tray()
			}
		},
		OnShutdown: func(context.Context) { app.keysMu.Lock(); app.clearKeys(); app.keysMu.Unlock(); systray.Quit() },
	})
	if err != nil {
		print(err.Error())
	}
}
