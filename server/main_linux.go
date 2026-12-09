package main

import (
	"flag"
	"fmt"
	"github.com/Teages/vTablet/internal/pointer"
	"log"
	"time"
)

func main() {
	addr := flag.String("addr", "127.0.0.1:23052", "listen address (use adb reverse for USB)")
	width := flag.Int("width", 1920, "target logical width for phone aspect ratio")
	height := flag.Int("height", 1080, "target logical height for phone aspect ratio")
	flag.StringVar(&pointer.Mode, "mode", "pen", "pen, pointer, or measure (receive statistics only)")
	directory := flag.String("web-dir", "", "serve Flutter web build directory for browser clients")
	diagnose := flag.Bool("diagnose", false, "create and destroy a device, then exit")
	preview := flag.Bool("preview", false, "emit sampled coordinates for the desktop window")
	flag.Parse()
	if *preview {
		pointer.Preview = true
		go func() {
			ticker := time.NewTicker(125 * time.Millisecond)
			defer ticker.Stop()
			var previous uint64
			for range ticker.C {
				count := pointer.Reports.Load()
				if count != previous {
					xy := pointer.Position.Load()
					fmt.Printf("sample %d %d %d\n", xy>>32, uint32(xy), count)
					previous = count
				}
			}
		}()
	}
	if *width < 1 || *height < 1 {
		log.Fatal("width and height must be positive")
	}
	if *diagnose {
		if pointer.Mode == "measure" {
			log.Fatal("select pen or pointer to diagnose uinput")
		}
		dev, err := pointer.Create("desktop")
		if err != nil {
			log.Fatal(err)
		}
		dev.Destroy()
		fmt.Println("uinput device creation and destruction succeeded")
		return
	}
	log.Fatal(serve(*addr, []ScreenData{{"desktop", "/digi/desktop", *width, *height}}, webClient{*directory, "http://" + *addr}))
}

func updateConnectState(count int) { log.Printf("connected clients: %d", count) }
