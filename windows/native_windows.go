package main

import (
	"errors"
	"github.com/jchv/go-webview2/pkg/edge"
	"golang.org/x/sys/windows"
	"path/filepath"
	"runtime"
	"syscall"
	"unsafe"
)

var user = windows.NewLazySystemDLL("user32.dll")
var findEx = user.NewProc("FindWindowExW")
var move = user.NewProc("SetWindowPos")
var show = user.NewProc("ShowWindow")
var isWin = user.NewProc("IsWindow")

func wide(s string) *uint16 { p, _ := windows.UTF16PtrFromString(s); return p }
func find(parent, after uintptr, class string) uintptr {
	name := wide(class)
	h, _, _ := findEx.Call(parent, after, uintptr(unsafe.Pointer(name)), 0)
	runtime.KeepAlive(name)
	return h
}
func notice(s string) {
	a, b := wide(s), wide("Video Wallpaper")
	user.NewProc("MessageBoxW").Call(0, uintptr(unsafe.Pointer(a)), uintptr(unsafe.Pointer(b)), 0x30)
}

type openFile struct {
	Size                           uint32
	Owner, Instance                uintptr
	Filter, Custom                 *uint16
	MaxCustom, FilterIndex         uint32
	File                           *uint16
	MaxFile                        uint32
	FileTitle                      *uint16
	MaxTitle                       uint32
	InitDir, Title                 *uint16
	Flags                          uint32
	Offset, Extension              uint16
	DefExt                         *uint16
	Data, Hook, Template, Reserved uintptr
	ReservedN, FlagsEx             uint32
}

func chooseFiles(owner uintptr) []string {
	buf := make([]uint16, 65536)
	filter := append(windows.StringToUTF16("MP4, M4V, MOV"), windows.StringToUTF16("*.mp4;*.mov;*.m4v")...)
	filter = append(filter, 0)
	var pick openFile
	pick.Size = uint32(unsafe.Sizeof(pick))
	pick.Owner = owner
	pick.File = &buf[0]
	pick.MaxFile = uint32(len(buf))
	pick.Filter = &filter[0]
	pick.Flags = 0x80000 | 0x200 | 0x1000 | 0x800 | 0x8 | 0x4
	ok, _, _ := windows.NewLazySystemDLL("comdlg32.dll").NewProc("GetOpenFileNameW").Call(uintptr(unsafe.Pointer(&pick)))
	runtime.KeepAlive(pick)
	if ok == 0 {
		return nil
	}
	names := []string{}
	begin := 0
	for i, c := range buf {
		if c != 0 {
			continue
		}
		if i == begin {
			break
		}
		names = append(names, windows.UTF16ToString(buf[begin:i]))
		begin = i + 1
	}
	if len(names) < 2 {
		return names
	}
	for i := 1; i < len(names); i++ {
		names[i] = filepath.Join(names[0], names[i])
	}
	return names[1:]
}

type rect struct{ Left, Top, Right, Bottom int32 }
type point struct{ X, Y int32 }

var metrics = user.NewProc("GetSystemMetrics")

func bounds() (uintptr, uintptr) {
	w, _, _ := metrics.Call(0)
	h, _, _ := metrics.Call(1)
	return w, h
}
func covered(screen rect) bool {
	fg, _, _ := user.NewProc("GetForegroundWindow").Call()
	if fg == 0 || find(fg, 0, "SHELLDLL_DefView") != 0 || fg == find(0, 0, "Progman") {
		return false
	}
	var r rect
	ok, _, _ := user.NewProc("GetWindowRect").Call(fg, uintptr(unsafe.Pointer(&r)))
	return ok != 0 && r.Left <= screen.Left && r.Top <= screen.Top && r.Right >= screen.Right && r.Bottom >= screen.Bottom
}

// Explorer has two desktop layouts. Never mount on a normal app or above its icon list.
func desktop() (uintptr, uintptr) {
	prog := find(0, 0, "Progman")
	if prog == 0 {
		return 0, 0
	}
	var result uintptr
	user.NewProc("SendMessageTimeoutW").Call(prog, 0x052C, 0xD, 1, 2, 1000, uintptr(unsafe.Pointer(&result)))
	icons := find(prog, 0, "SHELLDLL_DefView")
	if icons != 0 && find(prog, icons, "WorkerW") != 0 {
		return prog, icons
	}
	var layer uintptr
	enum := syscall.NewCallback(func(h, unused uintptr) uintptr {
		if find(h, 0, "SHELLDLL_DefView") != 0 {
			if w := find(0, h, "WorkerW"); w != 0 {
				layer = w
				return 0
			}
		}
		return 1
	})
	user.NewProc("EnumWindows").Call(enum, 0)
	return layer, 0
}

type background struct {
	view                 *edge.Chromium
	hwnd, parent, behind uintptr
	w, h                 uintptr
	loaded, paused, fit  bool
	screen               rect
	playing              string
}

func (b *background) resize() {
	if b.hwnd == 0 {
		return
	}
	b.w, b.h = uintptr(b.screen.Right-b.screen.Left), uintptr(b.screen.Bottom-b.screen.Top)
	pt := point{b.screen.Left, b.screen.Top}
	user.NewProc("ScreenToClient").Call(b.parent, uintptr(unsafe.Pointer(&pt)))
	move.Call(b.hwnd, b.behind, uintptr(pt.X), uintptr(pt.Y), b.w, b.h, 0x10)
	if b.view != nil {
		b.view.Resize()
	}
}
func (b *background) setup(cache, player string, callback func(string)) error {
	b.parent, b.behind = desktop()
	if b.parent == 0 {
		return errors.New("background")
	}
	ex := uintptr(0x08000020)
	if b.behind != 0 {
		ex |= 0x00080000
	}
	class := wide("Static")
	b.hwnd, _, _ = user.NewProc("CreateWindowExW").Call(ex, uintptr(unsafe.Pointer(class)), 0, 0x46000000, 0, 0, 1, 1, b.parent, 0, 0, 0)
	if b.hwnd == 0 {
		return errors.New("background")
	}
	if b.behind != 0 {
		user.NewProc("SetLayeredWindowAttributes").Call(b.hwnd, 0, 255, 2)
	}
	b.resize()
	chromium := edge.NewChromium()
	chromium.DataPath = cache
	chromium.MessageCallback = callback
	if !chromium.Embed(b.hwnd) {
		user.NewProc("DestroyWindow").Call(b.hwnd)
		b.hwnd = 0
		return errors.New("background")
	}
	b.view = chromium
	b.resize()
	chromium.Navigate(fileURI(player))
	return nil
}
func (b *background) apply(s State, hidden bool) {
	if b.view == nil || !b.loaded {
		return
	}
	if len(s.Items) == 0 {
		if b.playing == "" {
			return
		}
		b.view.Eval("document.querySelector('video').pause()")
		show.Call(b.hwnd, 0)
		b.playing = ""
		return
	}
	v := s.Items[s.Index]
	paused := s.Paused || hidden
	if b.playing == v.Src && b.paused == paused && s.Fit == b.fit {
		return
	}
	b.playing = v.Src
	b.paused = paused
	b.fit = s.Fit
	b.view.Eval("window.update(" + asJSON(v.Src) + "," + asJSON(paused) + "," + asJSON(s.Fit) + ")")
	show.Call(b.hwnd, 4)
}
