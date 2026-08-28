package tls

import "testing"

func TestRealityClientVersion(t *testing.T) {
	if got := realityClientVersion(&RealityConfig{}); got != [3]byte{26, 7, 28} {
		t.Fatalf("default REALITY client version = %v, want [26 7 28]", got)
	}

	custom := [3]byte{1, 2, 3}
	if got := realityClientVersion(&RealityConfig{ClientVer: custom}); got != custom {
		t.Fatalf("custom REALITY client version = %v, want %v", got, custom)
	}

	if got := realityClientVersion(nil); got != [3]byte{26, 7, 28} {
		t.Fatalf("nil REALITY config version = %v, want [26 7 28]", got)
	}
}
