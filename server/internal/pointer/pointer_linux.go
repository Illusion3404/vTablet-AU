package pointer

/*
#include <linux/uinput.h>
#include <unistd.h>
#include <errno.h>
#include <stdio.h>
#include <string.h>

static int setup(int fd, int pen) {
 struct uinput_setup dev = {0};
 dev.id.bustype = BUS_VIRTUAL;
 snprintf(dev.name,sizeof(dev.name),"vTablet-AU %s",pen ? "Pen" : "Pointer");
 if (ioctl(fd,UI_SET_EVBIT,EV_KEY)<0 || ioctl(fd,UI_SET_EVBIT,EV_ABS)<0 ||
     ioctl(fd,UI_SET_KEYBIT,pen ? BTN_TOOL_PEN : BTN_LEFT)<0 ||
     ioctl(fd,UI_SET_PROPBIT,INPUT_PROP_POINTER)<0) return -errno;
 if (pen && ioctl(fd,UI_SET_KEYBIT,BTN_TOUCH)<0) return -errno;
 const int codes[] = {ABS_X, ABS_Y, ABS_PRESSURE, ABS_TILT_X, ABS_TILT_Y};
 for(int i=0;i<(pen ? 5 : 2);i++){
  struct uinput_abs_setup axis={0};
  axis.code=codes[i];
  axis.absinfo.minimum=i>=3 ? -90 : 0;
  axis.absinfo.maximum=i<2 ? 32767 : i==2 ? 8192 : 90;
  axis.absinfo.resolution=i<2 ? 200 : 0;
  if(ioctl(fd,UI_ABS_SETUP,&axis)<0) return -errno;
 }
 if(ioctl(fd,UI_DEV_SETUP,&dev)<0 || ioctl(fd,UI_DEV_CREATE)<0) return -errno;
 return 0;
}

static int report(int fd,int pen,int x,int y,int pressure,int tx,int ty){
 struct input_event events[8]={0};
 int n=0;
 #define EMIT(t,c,v) do {events[n].type=t;events[n].code=c;events[n++].value=v;} while(0)
 if(pen){EMIT(EV_KEY,BTN_TOOL_PEN,1);}
 EMIT(EV_KEY,pen ? BTN_TOUCH : BTN_LEFT,pressure>0);
 EMIT(EV_ABS,ABS_X,x); EMIT(EV_ABS,ABS_Y,y);
 if(pen){EMIT(EV_ABS,ABS_PRESSURE,pressure);EMIT(EV_ABS,ABS_TILT_X,tx);EMIT(EV_ABS,ABS_TILT_Y,ty);}
 EMIT(EV_SYN,SYN_REPORT,0);
 ssize_t size=n*sizeof(events[0]);
 ssize_t result;
 do {result=write(fd,events,size);} while(result<0 && errno==EINTR);
 return result==size ? 0 : result<0 ? -errno : -EIO;
}
*/
import "C"
import (
	"fmt"
	"log"
	"os"
	"sync/atomic"
	"syscall"
	"time"
)

var Mode = "pen"
var Preview bool
var Position atomic.Uint64
var Reports atomic.Uint64

type AbsPointer struct {
	file               *os.File
	windowStart        time.Time
	previousReport     time.Time
	reports            int
	maxInterval        time.Duration
	pen                C.int
	X, Y, TiltX, TiltY int32
	Pressure           uint32
}

func Create(_ string) (AbsPointer, error) {
	var pd AbsPointer
	switch Mode {
	case "pen":
		pd.pen = 1
	case "measure":
		return pd, nil
	case "pointer":
	default:
		return pd, fmt.Errorf("unknown device mode %q", Mode)
	}
	f, err := os.OpenFile("/dev/uinput", os.O_WRONLY, 0)
	if err != nil {
		return pd, fmt.Errorf("open uinput (check module and user access): %w", err)
	}
	if result := C.setup(C.int(f.Fd()), pd.pen); result < 0 {
		f.Close()
		return pd, fmt.Errorf("configure uinput: %w", syscall.Errno(-result))
	}
	pd.file = f
	return pd, nil
}

func (p *AbsPointer) Update() error {
	if Preview {
		Position.Store(uint64(uint32(p.X))<<32 | uint64(uint32(p.Y)))
		Reports.Add(1)
	}
	if p.file == nil {
		now := time.Now()
		if p.windowStart.IsZero() {
			p.windowStart = now
		}
		if !p.previousReport.IsZero() {
			if gap := now.Sub(p.previousReport); gap > p.maxInterval {
				p.maxInterval = gap
			}
		}
		p.previousReport = now
		p.reports++
		if elapsed := now.Sub(p.windowStart); elapsed >= time.Second {
			log.Printf("received %.1f reports/s, longest interval %v", float64(p.reports)/elapsed.Seconds(), p.maxInterval)
			p.windowStart = now
			p.maxInterval = 0
			p.reports = 0
		}
		return nil
	}
	result := C.report(C.int(p.file.Fd()), p.pen, C.int(p.X), C.int(p.Y), C.int(p.Pressure), C.int(p.TiltX*90/32767), C.int(p.TiltY*90/32767))
	if result < 0 {
		return syscall.Errno(-result)
	}
	return nil
}

func (p *AbsPointer) Destroy() {
	if p.file != nil {
		p.file.Close()
	}
} // Closing the last descriptor destroys the kernel device.
