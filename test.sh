#!/bin/sh
# Compare cgo call overhead across Go releases.
#
# Requires:
#   go install golang.org/dl/go1.25.14@latest && go1.25.14 download
#   go install golang.org/dl/go1.26.11@latest && go1.26.11 download
#   go install golang.org/dl/go1.27.4@latest  && go1.27.4 download
#   go install golang.org/x/perf/cmd/benchstat@latest
#
# Optionally set GOTIP to the go command of a development build
# (e.g. GOTIP=$HOME/dev/go/bin/go) to include it in the comparison.
set -e

GO125=${GO125:-go1.25.14}
GO126=${GO126:-go1.26.11}
GO127=${GO127:-go1.27.4}
COUNT=${COUNT:-10}

export CGO_ENABLED=1
export GOTOOLCHAIN=local

run() {
	echo "### $($1 version)" >&2
	$1 test -bench . -count=$COUNT 2>&1 | tee "$2"
}

run "$GO125" go1.25.log
run "$GO126" go1.26.log
run "$GO127" go1.27.log
logs="go1.25.log go1.26.log go1.27.log"

if [ -n "$GOTIP" ]; then
	run "$GOTIP" gotip.log
	logs="$logs gotip.log"
fi

benchstat $logs | tee result.txt
