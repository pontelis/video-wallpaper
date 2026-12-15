package main

import (
	"context"
	"os"
	"testing"
)

func TestWindowsFrameExtraction(t *testing.T) {
	path := os.Getenv("VW_TEST_VIDEO")
	if path == "" {
		t.Skip("set VW_TEST_VIDEO to a short, local MP4 to exercise WinRT")
	}
	if err := applyFrame(context.Background(), path, true); err != nil {
		t.Fatal(err)
	}
}
