package outbound

import (
	"crypto/ecdh"
	"encoding/base64"
	"encoding/hex"
	"errors"
	"fmt"
	"strconv"
	"strings"

	tlsC "github.com/metacubex/mihomo/component/tls"
)

type RealityOptions struct {
	PublicKey string `proxy:"public-key"`
	ShortID   string `proxy:"short-id,omitempty"`

	SupportX25519MLKEM768 bool   `proxy:"support-x25519mlkem768,omitempty"`
	ClientVer             string `proxy:"client-ver,omitempty"`
}

func parseRealityClientVersion(value string) ([3]byte, error) {
	var version [3]byte
	parts := strings.Split(value, ".")
	if len(parts) != len(version) {
		return version, fmt.Errorf("invalid REALITY client-ver %q: expected x.y.z", value)
	}
	for index, part := range parts {
		if part == "" {
			return version, fmt.Errorf("invalid REALITY client-ver %q: expected x.y.z", value)
		}
		for _, char := range part {
			if char < '0' || char > '9' {
				return version, fmt.Errorf("invalid REALITY client-ver %q: expected x.y.z", value)
			}
		}
		component, err := strconv.ParseUint(part, 10, 8)
		if err != nil {
			return version, fmt.Errorf("invalid REALITY client-ver %q: components must be in range 0-255", value)
		}
		version[index] = byte(component)
	}
	if version == [3]byte{} {
		return version, fmt.Errorf("invalid REALITY client-ver %q: version must be non-zero", value)
	}
	return version, nil
}

func (o RealityOptions) Parse() (*tlsC.RealityConfig, error) {
	if o.PublicKey != "" {
		config := new(tlsC.RealityConfig)
		config.SupportX25519MLKEM768 = o.SupportX25519MLKEM768

		const x25519ScalarSize = 32
		publicKey, err := base64.RawURLEncoding.DecodeString(o.PublicKey)
		if err != nil || len(publicKey) != x25519ScalarSize {
			return nil, errors.New("invalid REALITY public key")
		}
		config.PublicKey, err = ecdh.X25519().NewPublicKey(publicKey)
		if err != nil {
			return nil, fmt.Errorf("fail to create REALITY public key: %w", err)
		}

		n := hex.DecodedLen(len(o.ShortID))
		if n > tlsC.RealityMaxShortIDLen {
			return nil, errors.New("invalid REALITY short id")
		}
		n, err = hex.Decode(config.ShortID[:], []byte(o.ShortID))
		if err != nil || n > tlsC.RealityMaxShortIDLen {
			return nil, errors.New("invalid REALITY short ID")
		}

		if o.ClientVer != "" {
			clientVersion, err := parseRealityClientVersion(o.ClientVer)
			if err != nil {
				return nil, err
			}
			config.ClientVer = clientVersion
		}

		return config, nil
	}
	return nil, nil
}
