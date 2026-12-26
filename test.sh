#!/bin/sh
set -eu

EXIT_USAGE=2
IMAGE=headerphant-valgrind

cd -- "$(dirname -- "$0")"

if [ "$#" -eq 0 ]; then
	set -- tests/test_*.c
elif [ "$#" -eq 1 ] && [ -f "tests/test_$1.c" ]; then
	exercise=$1
	set -- "tests/test_$1.c"
else
	echo "Usage: $0 [exercise] (e.g. $0 arena)" >&2
	exit "$EXIT_USAGE"
fi

# No Valgrind here (e.g. Apple Silicon): rerun this script in a Linux container.
if ! command -v valgrind >/dev/null 2>&1; then
	if ! docker info >/dev/null 2>&1; then
		echo "$0: needs Valgrind, or a running Docker to provide it." >&2
		echo "To run a test without memory checks: make test_arena && ./build/test_arena" >&2
		exit 1
	fi

	echo "Valgrind not found, using Docker..." >&2
	docker build --quiet --tag "$IMAGE" - < Dockerfile >/dev/null

	# A terminal keeps test output line-buffered, so it isn't lost on a crash,
	# and lets Ctrl-C reach a hung test.
	tty=
	if [ -t 0 ] && [ -t 1 ]; then tty=--interactive\ --tty; fi

	# The tmpfs keeps Linux binaries apart from the host's own build/.
	exec docker run --rm --init $tty \
		--ulimit core=0 \
		--volume "$PWD:/src" \
		--tmpfs /src/build:exec \
		"$IMAGE" ./test.sh ${exercise:+"$exercise"}
fi

for source in "$@"; do
	test=${source##*/}
	test=${test%.c}
	make "$test"
	valgrind --tool=memcheck \
		--leak-check=full \
		--show-leak-kinds=all \
		--errors-for-leak-kinds=all \
		--track-origins=yes \
		--error-exitcode=1 \
		"./build/$test"
done
