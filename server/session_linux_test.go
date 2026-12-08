package main

import (
	"encoding/hex"
	"github.com/Teages/vTablet/internal/pointer"
	"golang.org/x/net/websocket"
	"net/http/httptest"
	"strings"
	"testing"
	"time"
)

func TestSessionReconnect(t *testing.T) {
	original := pointer.Mode
	pointer.Mode = "measure"
	defer func() { pointer.Mode = original }()
	server := httptest.NewServer(routes([]ScreenData{{"desktop", "/digi/desktop", 1920, 1080}}, webClient{}))
	defer server.Close()
	url := "ws" + strings.TrimPrefix(server.URL, "http") + "/digi/desktop"
	dial := func() (*websocket.Conn, error) { return websocket.Dial(url, "", "https://vtablet.teages.xyz") }
	first, err := dial()
	if err != nil {
		t.Fatal(err)
	}
	defer first.Close()
	first.SetDeadline(time.Now().Add(2 * time.Second))
	second, err := dial()
	if err == nil {
		second.Close()
		t.Fatal("accepted second controller")
	}
	packet, _ := hex.DecodeString(golden + "0000ffffffffffef")
	if err := websocket.Message.Send(first, packet); err != nil {
		t.Fatal(err)
	}
	var reply string
	if err := websocket.Message.Receive(first, &reply); err != nil || reply != "-17" {
		t.Fatal(reply, err)
	}
	first.Close()
	deadline := time.Now().Add(2 * time.Second)
	for time.Now().Before(deadline) {
		next, err := dial()
		if err == nil {
			defer next.Close()
			next.SetDeadline(deadline)
			// A partial packet closes the session before applying any records.
			if err := websocket.Message.Send(next, []byte{3}); err != nil {
				t.Fatal(err)
			}
			if err := websocket.Message.Receive(next, &reply); err == nil {
				t.Fatal("expected disconnect")
			}
			return
		}
		time.Sleep(time.Millisecond * 10)
	}
	t.Fatal("controller slot remained busy")
}
