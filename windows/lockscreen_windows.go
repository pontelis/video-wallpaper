package main

import (
	"context"
	_ "embed"
	"os"
	"os/exec"
	"path/filepath"
	"syscall"
	"time"

	"golang.org/x/sys/windows"
)

//go:embed lockscreen.ps1
var frameScript string

// No shell interpolation, elevation, temporary JPEG, or changes to sign-in policy.
func applyFrame(ctx context.Context, path string, preview bool) error {
	root, err := windows.GetSystemDirectory()
	if err != nil {
		return err
	}
	exe := filepath.Join(root, "WindowsPowerShell", "v1.0", "powershell.exe")
	ctx, cancel := context.WithTimeout(ctx, 35*time.Second)
	defer cancel()
	cmd := exec.CommandContext(ctx, exe, "-NoProfile", "-NonInteractive", "-Command", frameScript)
	cmd.SysProcAttr = &syscall.SysProcAttr{HideWindow: true}
	mode := "0"
	if preview {
		mode = "1"
	}
	cmd.Env = append(os.Environ(), "VW_MEDIA="+path, "VW_PREVIEW_ONLY="+mode)
	if preview {
		cmd.Stderr = os.Stderr
	}
	return cmd.Run()
}
