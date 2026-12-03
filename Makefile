MINIFY ?= minify
DIST   ?= dist

.PHONY: minify clean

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
