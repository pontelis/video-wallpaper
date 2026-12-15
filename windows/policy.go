package main

// Power readings are optional on desktops and on some external UPS devices.
func powerPause(mode int, unplugged bool, percent int) bool {
	return unplugged && (mode == 2 || (mode == 1 && percent >= 0 && percent <= 20))
}

type Display struct {
	ID   string `json:"id"`
	Name string `json:"name"`
}

func (s *State) block(energy, hidden bool) string {
	if energy {
		return "saving"
	}
	if hidden && s.Hide {
		return "covered"
	}
	return ""
}
