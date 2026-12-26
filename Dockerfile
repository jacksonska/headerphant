# Toolchain for running the unit tests under Valgrind on machines that can't
# install it (e.g. Apple Silicon). test.sh builds and runs this automatically.
FROM ubuntu:24.04

RUN apt-get update \
	&& apt-get install -y --no-install-recommends gcc libc6-dev libc6-dbg make valgrind \
	&& rm -rf /var/lib/apt/lists/*

WORKDIR /src
