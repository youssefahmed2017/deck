PREFIX ?= $(HOME)/.local
BINDIR  = $(PREFIX)/bin
SHAREDIR = $(PREFIX)/share/deck

.PHONY: install uninstall test lint
install:
	install -Dm755 bin/deck $(DESTDIR)$(BINDIR)/deck
	install -Dm644 lib/bench.sh $(DESTDIR)$(SHAREDIR)/bench.sh
	install -Dm644 share/cheatsheet.md $(DESTDIR)$(SHAREDIR)/cheatsheet.md
	install -Dm644 completions/deck.bash $(DESTDIR)$(PREFIX)/share/bash-completion/completions/deck
	install -Dm644 completions/deck.zsh $(DESTDIR)$(PREFIX)/share/zsh/site-functions/_deck
	install -Dm644 completions/deck.fish $(DESTDIR)$(PREFIX)/share/fish/vendor_completions.d/deck.fish

uninstall:
	rm -f $(DESTDIR)$(BINDIR)/deck
	rm -rf $(DESTDIR)$(SHAREDIR)
	rm -f $(DESTDIR)$(PREFIX)/share/bash-completion/completions/deck \
	      $(DESTDIR)$(PREFIX)/share/zsh/site-functions/_deck \
	      $(DESTDIR)$(PREFIX)/share/fish/vendor_completions.d/deck.fish

test:
	bash tests/run.sh

lint:
	shellcheck -S warning -x bin/deck lib/bench.sh tests/run.sh
