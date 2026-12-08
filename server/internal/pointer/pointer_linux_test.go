package pointer

import (
	"encoding/binary"
	"os"
	"reflect"
	"syscall"
	"testing"
)

func TestKernelReport(t *testing.T) {
	type event struct {
		Time       syscall.Timeval
		Type, Code uint16
		Value      int32
	}
	for _, pen := range []bool{true, false} {
		r, w, err := os.Pipe()
		if err != nil {
			t.Fatal(err)
		}
		p := AbsPointer{file: w, X: 12, Y: 32767, Pressure: 42, TiltX: -32767, TiltY: 32767}
		want := []event{{Type: 1, Code: 0x110, Value: 1}, {Type: 3, Code: 0, Value: 12}, {Type: 3, Code: 1, Value: 32767}}
		if pen {
			p.pen = 1
			want[0].Code = 0x14a
			want = append([]event{{Type: 1, Code: 0x140, Value: 1}}, want...)
			want = append(want, event{Type: 3, Code: 24, Value: 42}, event{Type: 3, Code: 26, Value: -90}, event{Type: 3, Code: 27, Value: 90})
		}
		want = append(want, event{})
		if err := p.Update(); err != nil {
			t.Fatal(err)
		}
		p.Destroy()
		got := make([]event, len(want))
		if err := binary.Read(r, binary.NativeEndian, got); err != nil {
			t.Fatal(err)
		}
		r.Close()
		if !reflect.DeepEqual(got, want) {
			t.Errorf("pen=%t got %v want %v", pen, got, want)
		}
	}
}
