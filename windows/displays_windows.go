package main

import (
	"golang.org/x/sys/windows"
	"syscall"
	"unsafe"
)

type monitorInfo struct {
	Size         uint32
	Bounds, Work rect
	Flags        uint32
	Device       [32]uint16
}

var monitors []monitorInfo
var monitorCallback = syscall.NewCallback(func(h, dc, r, data uintptr) uintptr {
	var info monitorInfo
	info.Size = uint32(unsafe.Sizeof(info))
	ok, _, _ := user.NewProc("GetMonitorInfoW").Call(h, uintptr(unsafe.Pointer(&info)))
	if ok != 0 {
		monitors = append(monitors, info)
	}
	return 1
})

func refreshDisplays(s *State) {
	monitors = nil
	user.NewProc("EnumDisplayMonitors").Call(0, 0, monitorCallback, 0)
	s.Displays = []Display{}
	for _, m := range monitors {
		id := windows.UTF16ToString(m.Device[:])
		name := id
		if len(name) > 4 {
			name = name[4:]
		}
		s.Displays = append(s.Displays, Display{id, name})
	}
}
func target(id string) rect {
	var primary rect
	for _, m := range monitors {
		if id == windows.UTF16ToString(m.Device[:]) {
			return m.Bounds
		}
		if m.Flags&1 != 0 {
			primary = m.Bounds
		}
	}
	if primary.Right == 0 {
		w, h := bounds()
		return rect{0, 0, int32(w), int32(h)}
	}
	return primary
}

var getBattery = windows.NewLazySystemDLL("kernel32.dll").NewProc("GetSystemPowerStatus")

func batteryBlocked(mode int) bool {
	if mode == 0 {
		return false
	}
	var status struct {
		AC, Flags, Level, Mode byte
		Remaining, Full        uint32
	}
	ok, _, _ := getBattery.Call(uintptr(unsafe.Pointer(&status)))
	return ok != 0 && powerPause(mode, status.AC == 0, int(status.Level))
}
