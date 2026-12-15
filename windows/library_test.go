package main

import (
	"os"
	"path/filepath"
	"testing"
)

func TestPlaylist(t *testing.T) {
	s := State{Seconds: 300}
	s.mutate(Action{Type: "next"})
	d := t.TempDir()
	paths := []string{}
	for _, name := range []string{"1.mp4", "2 #.mp4", "кино.MP4", "none.txt"} {
		p := filepath.Join(d, name)
		if err := os.WriteFile(p, []byte{1}, 0600); err != nil {
			t.Fatal(err)
		}
		paths = append(paths, p)
	}
	s.add(paths)
	s.add(paths)
	if len(s.Items) != 3 {
		t.Fatal("filter")
	}
	for _, want := range []int{1, 2, 0} {
		s.mutate(Action{Type: "next"})
		if s.Index != want {
			t.Fatal("rotation")
		}
	}
	s.mutate(Action{Type: "previous"})
	last := s.Items[2].ID
	s.mutate(Action{Type: "remove", ID: s.Items[0].ID})
	if s.Index != 1 || s.Items[1].ID != last {
		t.Fatal("selection changed")
	}
	s.mutate(Action{Type: "pause"})
	if !s.Paused {
		t.Fatal("pause")
	}
	s.mutate(Action{Type: "interval", Value: 0})
	if s.Seconds != 0 {
		t.Fatal("disable rotation")
	}
	for len(s.Items) > 0 {
		s.mutate(Action{Type: "remove", ID: s.Items[0].ID})
	}
	if s.Index != 0 || s.Paused {
		t.Fatal("empty")
	}
}

func TestEnergy(t *testing.T) {
	for _, n := range []int{-1, 0, 20, 21, 100, 255} {
		for _, unplugged := range []bool{false, true} {
			if powerPause(0, unplugged, n) || powerPause(1, unplugged, n) != (unplugged && n >= 0 && n <= 20) || powerPause(2, unplugged, n) != unplugged {
				t.Fatal(n, unplugged)
			}
		}
	}
	s := State{Paused: true, Hide: true}
	if s.block(true, false) != "saving" || s.block(false, false) != "" || !s.Paused {
		t.Fatal("manual pause lost")
	}
}
func TestShuffle(t *testing.T) {
	s := State{Items: []Video{{}, {}, {}}, Shuffle: true}
	for i := 0; i < 100; i++ {
		before := s.Index
		s.mutate(Action{Type: "next"})
		if before == s.Index {
			t.Fatal("repeat")
		}
	}
}

func TestLockIsOptInAndTracksSelectionAcrossMissingFiles(t *testing.T) {
	dir := t.TempDir()
	playlist := filepath.Join(dir, "playlist.json")
	s := readState(playlist)
	for _, name := range []string{"1.mp4", "a # 你好.mp4", "3.mp4"} {
		file := filepath.Join(dir, name)
		if err := os.WriteFile(file, []byte("test"), 0600); err != nil {
			t.Fatal(err)
		}
		s.add([]string{file})
	}
	s.Index = 1
	if s.frameTarget() != "" {
		t.Fatal("lock sync is opt-in")
	}
	s.mutate(Action{Type: "syncLock", Value: 1})
	if err := saveState(playlist, s); err != nil {
		t.Fatal(err)
	}
	if err := os.Remove(filepath.Join(dir, "1.mp4")); err != nil {
		t.Fatal(err)
	}
	reloaded := readState(playlist)
	if reloaded.frameTarget() != filepath.Join(dir, "a # 你好.mp4") {
		t.Fatal(reloaded)
	}
	reloaded.mutate(Action{Type: "next"})
	if reloaded.frameTarget() != filepath.Join(dir, "3.mp4") {
		t.Fatal("wrong lock frame on rotation")
	}
	reloaded.mutate(Action{Type: "syncLock", Value: 0})
	if reloaded.frameTarget() != "" {
		t.Fatal("disable")
	}
	for _, url := range []string{"https://invalid.example/x", "file://remote/other.mp4", "file:relative.mp4", "file:////server/share/test.mp4"} {
		if localPath(url) != "" {
			t.Fatalf("expected to reject %v", url)
		}
	}
}

func TestPreserveUnreadablePlaylist(t *testing.T) {
	path := filepath.Join(t.TempDir(), "playlist.json")
	for _, invalid := range []string{"{", "null", "{}", `{"items":null}`} {
		if err := os.WriteFile(path, []byte(invalid), 0600); err != nil {
			t.Fatal(err)
		}
		if saveState(path, readState(path)) == nil {
			t.Fatal("overwrote invalid file")
		}
		if data, err := os.ReadFile(path); err != nil || string(data) != invalid {
			t.Fatal("data lost")
		}
	}
}
