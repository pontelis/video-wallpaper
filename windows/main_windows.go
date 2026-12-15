package main

import (
	"context"
	_ "embed"
	"encoding/json"
	webview "github.com/jchv/go-webview2"
	"golang.org/x/sys/windows"
	"os"
	"path/filepath"
	"runtime"
	"time"
)

//go:embed index.html
var ui []byte

//go:embed player.html
var player []byte

func asJSON(v any) string { b, _ := json.Marshal(v); return string(b) }
func main() {
	runtime.LockOSThread()
	mutex, err := windows.CreateMutex(nil, false, wide("Local\\VideoWallpaperPlayerV1"))
	if err == windows.ERROR_ALREADY_EXISTS {
		notice("Video Wallpaper • ✓")
		return
	}
	if err == nil {
		defer windows.CloseHandle(mutex)
	}
	dir, err := os.UserCacheDir()
	if err != nil {
		notice(err.Error())
		return
	}
	dir = filepath.Join(dir, "Video Wallpaper")
	if err = os.MkdirAll(dir, 0700); err != nil {
		notice(err.Error())
		return
	}
	for file, content := range map[string][]byte{"index.html": ui, "player.html": player} {
		if err = os.WriteFile(filepath.Join(dir, file), content, 0600); err != nil {
			notice(err.Error())
			return
		}
	}
	cache := filepath.Join(dir, "WebView2")
	p := filepath.Join(dir, "playlist.json")
	s := readState(p)
	refreshDisplays(&s)
	panel := webview.NewWithOptions(webview.WebViewOptions{DataPath: cache, AutoFocus: true, WindowOptions: webview.WindowOptions{Title: "Video Wallpaper", IconId: 2, Width: 890, Height: 595, Center: true}})
	if panel == nil {
		notice("Microsoft Edge WebView2 Runtime")
		return
	}
	defer panel.Destroy()
	panel.SetSize(740, 540, webview.HintMin)
	hwnd := uintptr(panel.Window())
	var bg background
	var frames frameSync
	defer frames.stop()
	var due time.Time
	updateBlock := func() bool {
		old := s.Blocked
		s.Blocked = s.block(batteryBlocked(s.Energy), s.Hide && covered(target(s.Display)))
		if s.Blocked != old && (s.Blocked == "saving" || old == "saving") {
			due = time.Now().Add(time.Duration(s.Seconds) * time.Second)
		}
		return s.Blocked != old
	}
	publish := func() { panel.Eval("window.wallpaperState?.(" + asJSON(s) + ")") }
	received := func(msg string) {
		panel.Dispatch(func() {
			if msg == "loaded" {
				bg.loaded = true
				bg.apply(s, s.Blocked != "")
			}
			if msg == "failed" {
				s.Error = "fail"
				publish()
			}
		})
	}
	apply := func(persist bool) {
		s.Error = ""
		refreshDisplays(&s)
		if t := target(s.Display); t != bg.screen {
			bg.screen = t
			bg.resize()
		}
		updateBlock()
		if len(s.Items) > 0 && bg.hwnd == 0 {
			if err := bg.setup(cache, filepath.Join(dir, "player.html"), received); err != nil {
				s.Error = "background"
			}
		}
		bg.apply(s, s.Blocked != "")
		due = time.Now().Add(time.Duration(s.Seconds) * time.Second)
		frames.update(&s, panel.Dispatch, func(ctx context.Context, path string) error {
			return applyFrame(ctx, path, false)
		}, publish)
		if s.readOnly || (persist && saveState(p, s) != nil) {
			s.Error = "save"
		}
		publish()
	}
	err = panel.Bind("hostMessage", func(raw string) {
		var a Action
		if json.Unmarshal([]byte(raw), &a) != nil {
			return
		}
		panel.Dispatch(func() {
			switch a.Type {
			case "quit":
				panel.Terminate()
				return
			case "import":
				start := len(s.Items)
				s.add(chooseFiles(hwnd))
				if len(s.Items) > start {
					s.Index = start
					s.Paused = false
				}
			case "ready":
			default:
				s.mutate(a)
			}
			apply(a.Type != "ready")
		})
	})
	if err != nil {
		notice(err.Error())
		return
	}
	panel.Navigate(fileURI(filepath.Join(dir, "index.html")))
	ticker := time.NewTicker(time.Second)
	defer ticker.Stop()
	go func() {
		for range ticker.C {
			panel.Dispatch(func() {
				if bg.hwnd != 0 {
					if ok, _, _ := isWin.Call(bg.hwnd); ok == 0 {
						bg = background{}
						apply(false)
						return
					}
					refreshDisplays(&s)
					if t := target(s.Display); t != bg.screen {
						bg.screen = t
						bg.resize()
						publish()
					}
				}
				if updateBlock() {
					publish()
				}
				if len(s.Items) > 1 && !s.Paused && s.Blocked != "saving" && s.Seconds > 0 && !due.IsZero() && time.Now().After(due) {
					s.mutate(Action{Type: "next"})
					apply(true)
				} else {
					bg.apply(s, s.Blocked != "")
				}
			})
		}
	}()
	panel.Run()
	if bg.hwnd != 0 {
		user.NewProc("DestroyWindow").Call(bg.hwnd)
	}
}
