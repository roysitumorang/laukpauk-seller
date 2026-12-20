// Serves the seller app's static files: one binary, standard library only. Only the app's own files are served
// (index.html, config.js, firebase-messaging-sw.js, css/, js/, vendor/), so the repo folder itself, or dist/ after
// `make minify`, can be served as it is.
//
//	make run                                  # build, stop the running one, start in the background
//	./laukpauk-seller -addr 127.0.0.1:3001 -dir .
package main

import (
	"context"
	"errors"
	"flag"
	"log"
	"net/http"
	"os"
	"os/signal"
	"path"
	"strings"
	"syscall"
	"time"
)

// servable: the app's own files; never the repo's (main.go, Makefile, README.md, the binary, its log, dotfiles)
func servable(p string) bool {
	switch p {
	case "/", "/index.html", "/config.js", "/firebase-messaging-sw.js":
		return true
	}
	if strings.Contains(p, "/.") {
		return false
	}
	return strings.HasPrefix(p, "/css/") || strings.HasPrefix(p, "/js/") || strings.HasPrefix(p, "/vendor/")
}

func main() {
	addr := flag.String("addr", "127.0.0.1:3001", "address to listen on")
	dir := flag.String("dir", ".", "the seller app's folder (with index.html)")
	flag.Parse()

	if _, err := os.Stat(path.Join(*dir, "index.html")); err != nil {
		log.Fatalf("no index.html in %s: %v", *dir, err)
	}
	files := http.FileServerFS(os.DirFS(*dir))

	handler := http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		p := path.Clean("/" + r.URL.Path)
		if !servable(p) {
			http.NotFound(w, r)
			return
		}
		h := w.Header()
		h.Set("X-Content-Type-Options", "nosniff")
		h.Set("Referrer-Policy", "strict-origin-when-cross-origin")
		switch {
		case p == "/firebase-messaging-sw.js":
			// the push service worker must never come from a stale cache
			h.Set("Cache-Control", "no-store")
		case strings.HasPrefix(p, "/vendor/"):
			// libraries change only with an update of the app
			h.Set("Cache-Control", "public, max-age=2592000")
		default:
			// file names have no hashes: browsers revalidate (cheap 304s), so a deploy shows at once
			h.Set("Cache-Control", "no-cache")
		}
		files.ServeHTTP(w, r)
	})

	server := &http.Server{
		Addr:              *addr,
		Handler:           handler,
		ReadHeaderTimeout: 10 * time.Second,
		ReadTimeout:       30 * time.Second,
		WriteTimeout:      60 * time.Second,
		IdleTimeout:       120 * time.Second,
	}

	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()
	go func() {
		log.Printf("serving %s on %s", *dir, *addr)
		if err := server.ListenAndServe(); err != nil && !errors.Is(err, http.ErrServerClosed) {
			log.Fatal(err)
		}
	}()
	<-ctx.Done()

	shutdown, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()
	if err := server.Shutdown(shutdown); err != nil {
		log.Printf("shutdown: %v", err)
	}
}
