package main

import (
	"encoding/json"
	"errors"
	"math/rand/v2"
	"net/url"
	"os"
	"path/filepath"
	"strings"
)

type Video struct {
	ID    string `json:"id"`
	Title string `json:"title"`
	Src   string `json:"src"`
}
type State struct {
	readOnly  bool
	SyncLock  bool      `json:"syncLock"`
	LockError bool      `json:"lockError,omitempty"`
	Language  string    `json:"language"`
	Energy    int       `json:"energy"`
	Hide      bool      `json:"hide"`
	Shuffle   bool      `json:"shuffle"`
	Fit       bool      `json:"fit"`
	Display   string    `json:"display"`
	Displays  []Display `json:"displays"`
	Blocked   string    `json:"blocked"`
	Items     []Video   `json:"items"`
	Index     int       `json:"index"`
	Seconds   int       `json:"seconds"`
	Paused    bool      `json:"paused"`
	System    string    `json:"system"`
	Error     string    `json:"error,omitempty"`
}
type Action struct {
	Type  string
	Value int
	ID    string
}

func fileURI(p string) string {
	path := filepath.ToSlash(p)
	if !strings.HasPrefix(path, "/") {
		path = "/" + path
	}
	return (&url.URL{Scheme: "file", Path: path}).String()
}
func (s *State) add(paths []string) {
	for _, p := range paths {
		ext := strings.ToLower(filepath.Ext(p))
		if ext != ".mp4" && ext != ".m4v" && ext != ".mov" {
			continue
		}
		info, err := os.Stat(p)
		if err != nil || !info.Mode().IsRegular() {
			continue
		}
		id := fileURI(p)
		exists := false
		for _, v := range s.Items {
			if strings.EqualFold(v.ID, id) {
				exists = true
				break
			}
		}
		if !exists {
			s.Items = append(s.Items, Video{id, strings.TrimSuffix(filepath.Base(p), filepath.Ext(p)), id})
		}
	}
}
func (s *State) mutate(a Action) {
	n := len(s.Items)
	switch a.Type {
	case "syncLock":
		s.SyncLock = a.Value == 1
	case "energy":
		if a.Value >= 0 && a.Value <= 2 {
			s.Energy = a.Value
		}
	case "hide":
		s.Hide = a.Value == 1
	case "shuffle":
		s.Shuffle = a.Value == 1
	case "fit":
		s.Fit = a.Value == 1
	case "language":
		s.Language = a.ID
	case "display":
		s.Display = a.ID
	}
	if a.Type == "interval" {
		switch a.Value {
		case 0, 60, 300, 600, 900, 1800, 3600:
			s.Seconds = a.Value
		}
	}
	if n == 0 {
		return
	}
	switch a.Type {
	case "pause":
		s.Paused = !s.Paused
	case "next", "previous":
		add := 1
		if s.Shuffle && n > 1 {
			add = 1 + rand.IntN(n-1)
		}
		if a.Type == "previous" {
			add = n - 1
		}
		s.Index = (s.Index + add) % n
		s.Paused = false
	case "select":
		if a.Value >= 0 && a.Value < n && s.Items[a.Value].ID == a.ID {
			s.Index = a.Value
			s.Paused = false
		}
	case "remove":
		for i, v := range s.Items {
			if v.ID != a.ID {
				continue
			}
			s.Items = append(s.Items[:i], s.Items[i+1:]...)
			if i < s.Index {
				s.Index--
			}
			if s.Index >= len(s.Items) {
				s.Index = 0
			}
			if n == 1 {
				s.Paused = false
			}
			break
		}
	}
}
func localPath(src string) string {
	u, err := url.Parse(src)
	if err != nil || u.Scheme != "file" || u.Host != "" || u.User != nil || !strings.HasPrefix(u.Path, "/") {
		return ""
	}
	path := u.Path
	if filepath.Separator == '\\' {
		path = strings.TrimPrefix(path, "/")
	}
	path = filepath.FromSlash(path)
	if !filepath.IsAbs(path) || strings.HasPrefix(path, `\\`) || strings.HasPrefix(path, "//") {
		return ""
	}
	return path
}

func readState(p string) State {
	s := State{Hide: true, Energy: 1, Display: "auto", Language: "system", System: "Windows", Seconds: 300, Items: []Video{}}
	b, err := os.ReadFile(p)
	if errors.Is(err, os.ErrNotExist) {
		return s
	}
	stored := s
	stored.Items = nil
	if err != nil || json.Unmarshal(b, &stored) != nil || stored.Items == nil {
		s.readOnly = true
		return s
	}
	s.mutate(Action{Type: "interval", Value: stored.Seconds})
	s.Language, s.Shuffle, s.Fit, s.Hide, s.Display = stored.Language, stored.Shuffle, stored.Fit, stored.Hide, stored.Display
	s.mutate(Action{Type: "energy", Value: stored.Energy})
	s.SyncLock = stored.SyncLock && len(stored.Items) == 0
	for i, v := range stored.Items {
		path := localPath(v.Src)
		if path == "" {
			continue
		}
		s.add([]string{path})
		// Removing an unavailable earlier item must not move the active clip.
		if i == stored.Index {
			for j, item := range s.Items {
				if strings.EqualFold(item.Src, v.Src) {
					s.Index = j
					s.SyncLock = stored.SyncLock
					break
				}
			}
		}
	}
	return s
}

// A failed write must leave the old playlist intact.
func saveState(path string, s State) error {
	if s.readOnly {
		return errors.New("preserving unreadable playlist")
	}
	s.Error, s.Blocked, s.Displays, s.LockError = "", "", nil, false
	data, err := json.Marshal(s)
	if err != nil {
		return err
	}
	tmp, err := os.CreateTemp(filepath.Dir(path), ".playlist-*")
	if err != nil {
		return err
	}
	defer os.Remove(tmp.Name())
	_, err = tmp.Write(data)
	closeErr := tmp.Close()
	if err != nil {
		return err
	}
	if closeErr != nil {
		return closeErr
	}
	return os.Rename(tmp.Name(), path)
}
