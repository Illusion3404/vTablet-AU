package main

import (
	"encoding/binary"
	"errors"
	"strconv"
	"time"

	"github.com/Teages/vTablet/internal/pointer"
	"github.com/Teages/vTablet/internal/protocol"
	"golang.org/x/net/websocket"
)

func clamp(v, low, high int32) int32 {
	if v < low {
		return low
	}
	if v > high {
		return high
	}
	return v
}

func decode(msg []byte, pd *pointer.AbsPointer, report func() error, ping func(string) error) error {
	if len(msg)%8 != 0 {
		return errors.New("incomplete wire record")
	}
	for len(msg) > 0 {
		kind := protocol.EventType(binary.BigEndian.Uint16(msg))
		code := binary.BigEndian.Uint16(msg[2:])
		v := int32(binary.BigEndian.Uint32(msg[4:]))
		msg = msg[8:]
		switch kind {
		case protocol.EvSyn:
			switch protocol.Syn(code) {
			case protocol.SynReport:
				if err := report(); err != nil {
					return err
				}
			case protocol.SynPing:
				if err := ping(strconv.FormatInt(int64(v), 10)); err != nil {
					return err
				}
			}
		case protocol.EvAbs:
			switch protocol.Abs(code) {
			case protocol.AbsX:
				pd.X = clamp(v, 0, 32767)
			case protocol.AbsY:
				pd.Y = clamp(v, 0, 32767)
			case protocol.AbsPressure:
				pd.Pressure = uint32(clamp(v, 0, 8192))
			case protocol.AbsTiltX:
				pd.TiltX = clamp(v, -32767, 32767)
			case protocol.AbsTiltY:
				pd.TiltY = clamp(v, -32767, 32767)
			}
		}
	}
	return nil
}

func pointerServices(uid string, c *websocket.Conn) error {
	pd, err := pointer.Create(uid)
	if err != nil {
		return err
	}
	defer pd.Destroy()
	updateConnectState(1)
	defer updateConnectState(0)
	c.MaxPayloadBytes = 4096
	ping := func(value string) error { return websocket.Message.Send(c, value) }
	for {
		var packet []byte
		c.SetDeadline(time.Now().Add(8 * time.Second))
		if err := websocket.Message.Receive(c, &packet); err != nil {
			return err
		}
		if string(packet) == "0000" {
			continue
		} // Preview 4 web greeting.
		if err := decode(packet, &pd, pd.Update, ping); err != nil {
			return err
		}
	}
}
