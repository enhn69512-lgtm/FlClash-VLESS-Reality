package outbound

import "testing"

const testRealityPublicKey = "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA"

func TestRealityOptionsParseClientVersion(t *testing.T) {
	config, err := (RealityOptions{
		PublicKey: testRealityPublicKey,
		ClientVer: "26.7.28",
	}).Parse()
	if err != nil {
		t.Fatalf("Parse() error = %v", err)
	}
	if config == nil {
		t.Fatal("Parse() returned nil config")
	}
	if config.ClientVer != [3]byte{26, 7, 28} {
		t.Fatalf("client version = %v, want [26 7 28]", config.ClientVer)
	}
}

func TestRealityOptionsParseClientVersionDefault(t *testing.T) {
	config, err := (RealityOptions{PublicKey: testRealityPublicKey}).Parse()
	if err != nil {
		t.Fatalf("Parse() error = %v", err)
	}
	if config == nil {
		t.Fatal("Parse() returned nil config")
	}
	if config.ClientVer != [3]byte{} {
		t.Fatalf("unset client version = %v, want zero value", config.ClientVer)
	}
}

func TestRealityOptionsParseClientVersionValidation(t *testing.T) {
	values := []string{
		"",
		"26.7",
		"26.7.28.1",
		"26.7.256",
		"-1.7.28",
		"26.7.28x",
		"0.0.0",
		" 26.7.28",
	}
	for _, value := range values {
		if value == "" {
			continue
		}
		t.Run(value, func(t *testing.T) {
			_, err := (RealityOptions{
				PublicKey: testRealityPublicKey,
				ClientVer: value,
			}).Parse()
			if err == nil {
				t.Fatalf("Parse() accepted invalid client version %q", value)
			}
		})
	}
}
