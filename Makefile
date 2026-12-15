MINIFY ?= minify
DIST   ?= dist
# the Go server (main.go): `make run` minifies the app into $(DIST), builds the server, stops the running one and starts
# it in the background serving $(DIST), on PORT from .env (copy .env.sample); `make run PORT=4001` overrides it and
# `make run DIR=.` serves the unminified sources
-include .env
PORT   ?= 3001
BIN    ?= laukpauk-seller
ADDR   ?= 127.0.0.1:$(PORT)
DIR    ?= $(DIST)
PID    ?= .server.pid
LOG    ?= server.log

.PHONY: minify clean build run stop

minify:
	@command -v $(MINIFY) >/dev/null || { echo "minify not found; install it with: go install github.com/tdewolff/minify/v2/cmd/minify@latest"; exit 1; }
	@test -f config.js || { echo "config.js not found; copy config.js.example to config.js and edit it"; exit 1; }
	@rm -rf $(DIST)
	@mkdir -p $(DIST)
	@$(MINIFY) -o $(DIST)/index.html index.html
	@$(MINIFY) -r -o $(DIST)/ css js
	@cp -r vendor $(DIST)/vendor
	@$(MINIFY) -o $(DIST)/firebase-messaging-sw.js firebase-messaging-sw.js
	@cp config.js $(DIST)/config.js
	@echo "minified into $(DIST)/"

clean:
	@rm -rf $(DIST)

build:
	@go build -o $(BIN) .

# minify (unless DIR=. serves the sources), build, stop the running server, start the new one detached (it outlives
# the terminal); output goes to $(LOG)
run: $(if $(filter $(DIST),$(DIR)),minify) build stop
	@nohup ./$(BIN) -addr $(ADDR) -dir $(DIR) >> $(LOG) 2>&1 & echo $$! > $(PID)
	@sleep 1
	@if kill -0 $$(cat $(PID)) 2>/dev/null; then \
		echo "running on $(ADDR), pid $$(cat $(PID)), log $(LOG)"; \
	else \
		echo "failed to start:"; tail -n 20 $(LOG); rm -f $(PID); exit 1; \
	fi

stop:
	@if [ -f $(PID) ] && kill -0 $$(cat $(PID)) 2>/dev/null; then \
		kill $$(cat $(PID)); \
		while kill -0 $$(cat $(PID)) 2>/dev/null; do sleep 0.2; done; \
		echo "stopped pid $$(cat $(PID))"; \
	fi
	@rm -f $(PID)
