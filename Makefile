# Package the upstream release with nFPM.
# Override the release with: make VERSION=x.y.z
ifndef VERSION
VERSION := $(shell curl -fsSL https://api.github.com/repos/pdfcpu/pdfcpu/releases/latest | jq -r .tag_name | sed s/^v//)
endif
FILE = pdfcpu_$(VERSION)_Linux_x86_64.tar.xz
URL = https://github.com/pdfcpu/pdfcpu/releases/download/v$(VERSION)/$(FILE)
NFPM_VERSION = v2.49.0
NFPM ?= bin/nfpm
CURL = curl -fsSL

.PHONY: all latest download setup-tools packages clean deb rpm apk
all: packages

latest:
	@echo "$(VERSION)"

$(NFPM):
	GOBIN=$(CURDIR)/bin go install github.com/goreleaser/nfpm/v2/cmd/nfpm@$(NFPM_VERSION)

setup-tools: $(NFPM)

# the file gets its final name only once verified
$(FILE):
	@test -n "$(VERSION)" || { echo "VERSION is empty" >&2; exit 1; }
	$(CURL) -o $@.part "$(URL)"
	$(CURL) https://github.com/pdfcpu/pdfcpu/releases/download/v$(VERSION)/checksums.txt | \
		awk -v f=$(FILE) '$$2 == f {print $$1 "  $@.part"}' | sha256sum -c -
	mv $@.part $@

download: $(FILE)

deb rpm apk: $(FILE) $(NFPM)
	rm -rf pkgroot && mkdir pkgroot
	tar -xf $(FILE) -C pkgroot --strip-components=1
	VERSION=$(VERSION) $(NFPM) package --packager $@ --target .
	rm -rf pkgroot

packages: deb rpm apk

clean:
	rm -rf *.deb *.rpm *.apk *.part *.minisig pkgroot pdfcpu_*_Linux_x86_64.tar.xz
