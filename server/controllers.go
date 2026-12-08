package main

import (
	"encoding/json"
	"log"
	"net/http"
	"sync/atomic"
	"time"

	"golang.org/x/net/websocket"
)

type ScreenData struct {
	Uid    string `json:"uid"`
	Path   string `json:"path"`
	Width  int    `json:"width"`
	Height int    `json:"height"`
}

type webClient struct {
	directory string
	origin    string
}

func routes(screens []ScreenData, client webClient) http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("/connect", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		w.Header().Set("Access-Control-Allow-Origin", "https://vtablet.teages.xyz")
		json.NewEncoder(w).Encode(screens)
	})
	var busy atomic.Bool
	for _, screen := range screens {
		uid := screen.Uid
		mux.Handle(screen.Path, http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			origin := r.Header.Get("Origin")
			if origin != "https://vtablet.teages.xyz" && origin != "http://localhost:23052" && !(client.directory != "" && origin == client.origin) {
				http.Error(w, "unrecognized client origin", http.StatusForbidden)
				return
			}
			if !busy.CompareAndSwap(false, true) {
				http.Error(w, "tablet already connected", http.StatusConflict)
				return
			}
			defer busy.Store(false)
			websocket.Handler(func(c *websocket.Conn) {
				if err := pointerServices(uid, c); err != nil {
					log.Printf("tablet session ended: %v", err)
				}
			}).ServeHTTP(w, r)
		}))
	}
	if client.directory != "" {
		mux.Handle("/", http.FileServer(http.Dir(client.directory)))
	} else {
		mux.HandleFunc("/", func(w http.ResponseWriter, r *http.Request) {
			http.Redirect(w, r, "https://vtablet.teages.xyz", http.StatusFound)
		})
	}
	return mux
}

func serve(addr string, screens []ScreenData, client webClient) error {
	server := &http.Server{Addr: addr, Handler: routes(screens, client), ReadHeaderTimeout: 5 * time.Second}
	log.Printf("listening on %s", addr)
	return server.ListenAndServe()
}
