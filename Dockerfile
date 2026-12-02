# Environment for the unit tests and ./demo.sh (Ubuntu 24.04, Clang 18, AFL++ 4.09c, Rust 1.97.0).
#   docker build -t c2rust-harness .
#   docker run --rm c2rust-harness ./demo.sh
#   docker run --rm c2rust-harness python3 -m unittest discover -s tests -t .
FROM ubuntu:24.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
      git ca-certificates curl python3 build-essential clang libclang-rt-18-dev cmake ninja-build afl++ binutils \
    && rm -rf /var/lib/apt/lists/*
RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --profile minimal --default-toolchain 1.97.0
ENV PATH=/root/.cargo/bin:$PATH
WORKDIR /harness
COPY . .
CMD ["./demo.sh"]
