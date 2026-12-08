package main

import (
	"flag"
	"fmt"
	"github.com/Teages/vTablet/internal/pointer"
	"log"
)

func main() {
	addr := flag.String("addr", "127.0.0.1:23052", "listen address (use adb reverse for USB)")
	width := flag.Int("width", 1920, "target logical width for phone aspect ratio")
	height := flag.Int("height", 1080, "target logical height for phone aspect ratio")
	flag.StringVar(&pointer.Mode, "mode", "pen", "pen, pointer, or measure (receive statistics only)")
	directory := flag.String("web-dir", "", "serve Flutter web build directory for browser clients")
	diagnose := flag.Bool("diagnose", false, "create and destroy a device, then exit")
	flag.Parse()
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
