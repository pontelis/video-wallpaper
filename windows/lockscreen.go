package main

import (
	"context"
	"time"
)

// Updates and completion notifications run on the panel thread. Replacing the
// context cancels both pending timers and the previous frame conversion.
type frameSync struct {
	target string
	cancel context.CancelFunc
}

func (s *State) frameTarget() string {
	if !s.SyncLock || s.Index < 0 || s.Index >= len(s.Items) {
		return ""
	}
	return localPath(s.Items[s.Index].Src)
}

func (f *frameSync) update(s *State, dispatch func(func()), apply func(context.Context, string) error, publish func()) {
	path := s.frameTarget()
	if path == f.target {
		return
	}
	f.stop()
	f.target = path
	s.LockError = false
	if path == "" {
		return
	}
	ctx, cancel := context.WithCancel(context.Background())
	f.cancel = cancel
	time.AfterFunc(650*time.Millisecond, func() {
		if ctx.Err() != nil {
			return
		}
		err := apply(ctx, path)
		if ctx.Err() != nil {
			return
		}
		dispatch(func() {
			if ctx.Err() == nil && err != nil {
				s.LockError = true
				publish()
			}
		})
	})
}
func (f *frameSync) stop() {
	if f.cancel != nil {
		f.cancel()
		f.cancel = nil
	}
	f.target = ""
}
