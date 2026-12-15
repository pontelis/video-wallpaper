package main

import (
	"context"
	"os"
	"path/filepath"
	"testing"
	"testing/synctest"
	"time"
)

func TestFrameSyncSupersedesAndCancelsPendingChanges(t *testing.T) {
	dir := t.TempDir()
	path := func(name string) string { return filepath.Join(dir, name+".mp4") }
	for _, name := range []string{"A", "B"} {
		if err := os.WriteFile(path(name), nil, 0600); err != nil {
			t.Fatal(err)
		}
	}
	synctest.Test(t, func(t *testing.T) {
		var frames frameSync
		defer frames.stop()
		s := State{SyncLock: true}
		s.add([]string{path("A"), path("B")})
		var writes []string
		update := func() {
			frames.update(&s, func(f func()) { f() }, func(_ context.Context, file string) error {
				writes = append(writes, file)
				return nil
			}, func() {})
		}
		update()
		s.mutate(Action{Type: "next"})
		update()
		time.Sleep(time.Second)
		synctest.Wait()
		if len(writes) != 1 || writes[0] != path("B") {
			t.Fatalf("expected only the final selection, got %v", writes)
		}
		s.mutate(Action{Type: "previous"})
		update()
		s.mutate(Action{Type: "syncLock", Value: 0})
		update()
		time.Sleep(time.Second)
		synctest.Wait()
		if len(writes) != 1 {
			t.Fatalf("pending frame applied after opt-out: %v", writes)
		}
	})
}
