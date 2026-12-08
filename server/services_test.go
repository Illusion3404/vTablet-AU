package main

import (
	"bytes"
	"encoding/hex"
	"errors"
	"github.com/Teages/vTablet/internal/pointer"
	"net/http"
	"net/http/httptest"
	"testing"
)

// Same golden frame as the Flutter encoder test, including signed tilt.
const golden = "0003000000007fff000300010000000000030018000020000003001affff80010003001b00007fff0000000000000000"

func TestDecodeFrame(t *testing.T) {
	frame, _ := hex.DecodeString(golden)
	var pd pointer.AbsPointer
	reports := 0
	report := func() error {
		reports++
		if pd.X != 32767 || pd.Y != 0 || pd.TiltX != -32767 || pd.TiltY != 32767 || pd.Pressure != 8192 {
			t.Fatal("wrong state", pd)
		}
		return nil
	}
	if err := decode(frame, &pd, report, nil); err != nil || reports != 1 {
		t.Fatal(reports, err)
	}
	if err := decode(append(frame, 1), &pd, report, nil); err == nil || reports != 1 {
		t.Fatal("accepted partial message")
	}
	injected := errors.New("write failed")
	if err := decode(frame, &pd, func() error { return injected }, nil); err != injected {
		t.Fatal(err)
	}
}
func TestPing(t *testing.T) {
	frame, _ := hex.DecodeString("0000ffffffffffef")
	var got string
	if err := decode(frame, nil, nil, func(s string) error { got = s; return nil }); err != nil || got != "-17" {
		t.Fatal(got, err)
	}
}
func TestDiscoveryAndOrigin(t *testing.T) {
	h := routes([]ScreenData{{"desktop", "/digi/desktop", 1920, 1080}}, webClient{})
	w := httptest.NewRecorder()
	h.ServeHTTP(w, httptest.NewRequest("GET", "/connect", nil))
	if w.Code != 200 || !bytes.Contains(w.Body.Bytes(), []byte(`"path":"/digi/desktop"`)) {
		t.Fatal(w.Body.String())
	}
	r := httptest.NewRequest("GET", "/digi/desktop", nil)
	r.Header.Set("Origin", "https://vtablet.teages.xy")
	w = httptest.NewRecorder()
	h.ServeHTTP(w, r)
	if w.Code != http.StatusForbidden {
		t.Fatal(w.Code)
	}
}
func BenchmarkDecodeReport(b *testing.B) {
	frame, _ := hex.DecodeString(golden)
	var pd pointer.AbsPointer
	report := func() error { return nil }
	b.ReportAllocs()
	for i := 0; i < b.N; i++ {
		decode(frame, &pd, report, nil)
	}
}
