SHELL := /usr/bin/env bash
.SHELLFLAGS := -eu -o pipefail -c

WORKERS ?= $(shell n=$$(nproc 2>/dev/null || getconf _NPROCESSORS_ONLN 2>/dev/null || echo 4); w=$$((n / 2)); [ $$w -lt 1 ] && w=1; echo $$w)

.PHONY: check-versions verify-push verify-full verify

check-versions:
	python3 -c "import xml.etree.ElementTree as ET, pathlib, sys; \
	parent = ET.parse('pom.xml'); version = parent.findtext('{*}version'); \
	mismatches = [(str(p), ET.parse(p).findtext('{*}parent/{*}version')) for m in parent.findall('{*}modules/{*}module') for p in [pathlib.Path(m.text) / 'pom.xml'] if ET.parse(p).findtext('{*}parent/{*}version') != version]; \
	sys.exit('\n'.join(f'{p} declares parent {d}, expected {version}' for p, d in mismatches)) if mismatches else None"

verify-push: check-versions
	./mvnw -B -ntp -Dinvoker.skip=true install
	cd babel-codegen-gradle-plugin && ./gradlew --no-daemon --console=plain --max-workers=$(WORKERS) assemble testClasses validatePlugins

verify-full: check-versions
	./mvnw -B -ntp install
	cd babel-codegen-gradle-plugin && ./gradlew --no-daemon --console=plain --max-workers=$(WORKERS) build

verify: verify-full
