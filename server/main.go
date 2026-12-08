//go:build windows

package main

import (
	"flag"
	"fmt"
	"github.com/Teages/go-vdigi"
	"github.com/Teages/go-vfile"
	_ "github.com/Teages/vTablet/internal/adb"
	"log"
)

func main() {
	addr := flag.String("addr", "0.0.0.0:23052", "http service address")
	flag.Parse()
	var screens []ScreenData
	for i := 0; i < vdigi.GetScreens().GetScreenCount(); i++ {
		screen, _ := vdigi.GetScreens().GetScreen(i)
		screens = append(screens, ScreenData{screen.Uid, fmt.Sprintf("/digi/%s", screen.Uid), screen.Width, screen.Height})
	}
	go func() { log.Fatal(serve(*addr, screens, webClient{})) }()
	initTray(func() {
		// onExit
		vfile.Close()
	})
}
