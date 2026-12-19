# Atajos de desarrollo para Aire.
.PHONY: test build app dmg snapshots clean

test:
	./test.sh

build:
	./build.sh

app:
	./build.sh --no-dmg

dmg:
	./scripts/package_dmg.sh

snapshots:
	./scripts/snapshots.sh /private/tmp/aire-snapshots

clean:
	rm -rf dist
	rm -rf "$${TMPDIR:-/tmp}/aire-build-$$(id -u)"
