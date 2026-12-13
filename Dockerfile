FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

# Base utilities and build dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl wget git gnupg unzip xz-utils file \
    build-essential pkg-config libreadline-dev libgc-dev libevent-dev libpng-dev bison flex libfl-dev \
    && rm -rf /var/lib/apt/lists/*

# External apt repositories: Node.js LTS & Microsoft (.NET 8 + PowerShell)
RUN curl -fsSL https://deb.nodesource.com/setup_22.x | bash - \
    && wget -q https://packages.microsoft.com/config/ubuntu/24.04/packages-microsoft-prod.deb -O /tmp/packages-microsoft-prod.deb \
    && dpkg -i /tmp/packages-microsoft-prod.deb \
    && rm -f /tmp/packages-microsoft-prod.deb

# Apt-packaged compilers, interpreters, and runtimes (mirrors .github/workflows/test.yml)
RUN apt-get update && apt-get install -y --no-install-recommends \
    gcc g++ gfortran gnat gnucobol gdc fp-compiler nim crystal \
    ghc sbcl elixir erlang-base clojure \
    openjdk-21-jdk golang-go nodejs python3 python3-pip ruby perl php-cli lua5.4 \
    swi-prolog-nox octave dotnet-sdk-8.0 powershell \
    ksh gawk fish tcl yabasic nasm iverilog gforth ocaml-nox guile-3.0 \
    valac jq sqlite3 clang ghostscript ghdl algol68g \
    binutils-riscv64-linux-gnu binutils-s390x-linux-gnu binutils-m68k-linux-gnu binutils-sh4-linux-gnu binutils-mips-linux-gnu qemu-user \
    gm2 regina-rexx emacs-nox vim \
    intercal beef m4 dc groff gdb cmake texlive-base sendmail-bin \
    inform6-compiler frotz povray csound clips \
    r-base-core gobjc gnustep-devel racket haxe mlton icont iconx rakudo \
    jasmin-sable xsltproc graphviz z3 gringo \
    && ln -sf /usr/bin/lua5.4 /usr/local/bin/lua \
    && rm -rf /var/lib/apt/lists/*

# Node-based languages (TypeScript, CoffeeScript, Dogescript)
RUN npm install -g ts-node typescript@^5 coffeescript dogescript

# Rust
RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
ENV PATH="/root/.cargo/bin:${PATH}"

# Swift (Ubuntu 24.04)
RUN curl -fsSL https://download.swift.org/swift-6.0.3-release/ubuntu2404/swift-6.0.3-RELEASE/swift-6.0.3-RELEASE-ubuntu24.04.tar.gz -o /tmp/swift.tar.gz \
    && tar -xzf /tmp/swift.tar.gz -C /usr/local \
    && mv /usr/local/swift-6.0.3-RELEASE-ubuntu24.04 /usr/local/swift \
    && rm -f /tmp/swift.tar.gz
ENV PATH="/usr/local/swift/usr/bin:${PATH}"

# JVM languages: Kotlin, Scala 3, Groovy 4
RUN curl -fsSL https://github.com/JetBrains/kotlin/releases/download/v2.0.21/kotlin-compiler-2.0.21.zip -o /tmp/kotlin.zip \
    && unzip -q /tmp/kotlin.zip -d /usr/local/kotlin \
    && ln -sf /usr/local/kotlin/kotlinc/bin/kotlinc /usr/local/bin/kotlinc \
    && rm -f /tmp/kotlin.zip \
    && curl -fsSL https://github.com/scala/scala3/releases/download/3.6.4/scala3-3.6.4-x86_64-pc-linux.tar.gz -o /tmp/scala3.tar.gz \
    && tar -xzf /tmp/scala3.tar.gz -C /usr/local \
    && mv /usr/local/scala3-3.6.4-x86_64-pc-linux /usr/local/scala3 \
    && ln -sf /usr/local/scala3/bin/scalac /usr/local/bin/scalac \
    && ln -sf /usr/local/scala3/bin/scala /usr/local/bin/scala \
    && rm -f /tmp/scala3.tar.gz \
    && curl -fsSL https://archive.apache.org/dist/groovy/4.0.26/distribution/apache-groovy-binary-4.0.26.zip -o /tmp/groovy.zip \
    && unzip -q /tmp/groovy.zip -d /usr/local \
    && mv /usr/local/groovy-4.0.26 /usr/local/groovy \
    && ln -sf /usr/local/groovy/bin/groovy /usr/local/bin/groovy \
    && rm -f /tmp/groovy.zip

# Dart, Zig, Julia, Wasmtime
RUN curl -fsSL https://storage.googleapis.com/dart-archive/channels/stable/release/latest/sdk/dartsdk-linux-x64-release.zip -o /tmp/dart.zip \
    && unzip -q /tmp/dart.zip -d /usr/local \
    && ln -sf /usr/local/dart-sdk/bin/dart /usr/local/bin/dart \
    && rm -f /tmp/dart.zip \
    && curl -fsSL https://ziglang.org/download/0.13.0/zig-linux-x86_64-0.13.0.tar.xz -o /tmp/zig.tar.xz \
    && tar -xJf /tmp/zig.tar.xz -C /usr/local \
    && mv /usr/local/zig-linux-x86_64-0.13.0 /usr/local/zig \
    && ln -sf /usr/local/zig/zig /usr/local/bin/zig \
    && rm -f /tmp/zig.tar.xz \
    && curl -fsSL https://julialang-s3.julialang.org/bin/linux/x64/1.10/julia-1.10.4-linux-x86_64.tar.gz -o /tmp/julia.tar.gz \
    && tar -xzf /tmp/julia.tar.gz -C /usr/local \
    && mv /usr/local/julia-1.10.4 /usr/local/julia \
    && ln -sf /usr/local/julia/bin/julia /usr/local/bin/julia \
    && rm -f /tmp/julia.tar.gz \
    && curl -fsSL https://github.com/bytecodealliance/wasmtime/releases/download/v27.0.0/wasmtime-v27.0.0-x86_64-linux.tar.xz -o /tmp/wasmtime.tar.xz \
    && tar -xJf /tmp/wasmtime.tar.xz -C /tmp \
    && install -m 755 /tmp/wasmtime-v27.0.0-x86_64-linux/wasmtime /usr/local/bin/wasmtime \
    && rm -rf /tmp/wasmtime.tar.xz /tmp/wasmtime-v27.0.0-x86_64-linux

# Solidity (solc + go-ethereum evm)
RUN curl -fsSL https://github.com/argotorg/solidity/releases/download/v0.8.28/solc-static-linux -o /usr/local/bin/solc \
    && chmod +x /usr/local/bin/solc \
    && curl -fsSL https://gethstore.blob.core.windows.net/builds/geth-alltools-linux-amd64-1.17.10-1df30b18.tar.gz -o /tmp/geth-alltools.tar.gz \
    && tar -xzf /tmp/geth-alltools.tar.gz --wildcards '*/evm' -O > /usr/local/bin/evm \
    && chmod +x /usr/local/bin/evm \
    && rm -f /tmp/geth-alltools.tar.gz

# Pharo 12 (Smalltalk)
RUN mkdir -p /opt/pharo \
    && cd /opt/pharo \
    && curl -fsSL https://get.pharo.org/64/120+vm | bash \
    && chmod a+rw /opt/pharo/Pharo.changes \
    && ln -sf /opt/pharo/pharo /usr/local/bin/pharo

# YottaDB (MUMPS)
RUN mkdir -p /tmp/ydb \
    && cd /tmp/ydb \
    && wget -q https://gitlab.com/YottaDB/DB/YDB/raw/master/sr_unix/ydbinstall.sh \
    && chmod +x ydbinstall.sh \
    && ./ydbinstall.sh --utf8 default \
    && YDB_DIR=$(ls -d /usr/local/lib/yottadb/r* | head -n 1) \
    && ln -sf "$YDB_DIR/mumps" /usr/local/bin/mumps \
    && ln -sf "$YDB_DIR/yottadb" /usr/local/bin/yottadb \
    && rm -rf /tmp/ydb

# Esolangs: Unlambda, LOLCODE (lci), Emojicode, Whitespace, Piet (npiet)
RUN curl -fsSL http://ftp.madore.org/pub/madore/unlambda/contrib/mandelson-unlambda.c -o /tmp/mandelson-unlambda.c \
    && gcc -O3 -include stdlib.h -include string.h -include unistd.h -Wno-implicit-function-declaration -Wno-return-type /tmp/mandelson-unlambda.c -o /usr/local/bin/unlambda \
    && rm -f /tmp/mandelson-unlambda.c \
    && git clone --depth 1 https://github.com/justinmeza/lci.git /tmp/lci \
    && cmake -S /tmp/lci -B /tmp/lci/build \
    && cmake --build /tmp/lci/build \
    && install -m 755 /tmp/lci/build/lci /usr/local/bin/lci \
    && rm -rf /tmp/lci \
    && curl -fsSL http://ftp.debian.org/debian/pool/main/n/ncurses/libtinfo5_6.4-4_amd64.deb -o /tmp/libtinfo5.deb \
    && dpkg -i /tmp/libtinfo5.deb \
    && rm -f /tmp/libtinfo5.deb \
    && curl -fsSL https://github.com/emojicode/emojicode/releases/download/v1.0-beta.2/Emojicode-1.0-beta.2-Linux-x86_64.tar.gz -o /tmp/emojicode.tar.gz \
    && tar -xzf /tmp/emojicode.tar.gz -C /tmp \
    && install -m 755 /tmp/Emojicode-1.0-beta.2-Linux-x86_64/emojicodec /usr/local/bin/emojicodec \
    && mkdir -p /usr/local/EmojicodePackages /usr/local/include/emojicode \
    && cp -r /tmp/Emojicode-1.0-beta.2-Linux-x86_64/packages/* /usr/local/EmojicodePackages/ \
    && cp -r /tmp/Emojicode-1.0-beta.2-Linux-x86_64/include/* /usr/local/include/emojicode/ \
    && rm -rf /tmp/emojicode.tar.gz /tmp/Emojicode-1.0-beta.2-Linux-x86_64 \
    && git clone --depth 1 https://github.com/wspace/wspace.git /tmp/wspace \
    && g++ -O3 /tmp/wspace/wspace.cpp -o /usr/local/bin/wspace \
    && rm -rf /tmp/wspace \
    && curl -fsSL https://www.bertnase.de/npiet/npiet-1.3h.tar.gz -o /tmp/npiet.tar.gz \
    && tar -xzf /tmp/npiet.tar.gz -C /tmp \
    && gcc -O3 -DHAVE_PNG_H /tmp/npiet-1.3h/npiet.c -lpng -o /usr/local/bin/npiet \
    && rm -rf /tmp/npiet.tar.gz /tmp/npiet-1.3h \
    && git clone --depth 1 https://github.com/VorpalBlade/cfunge.git /tmp/cfunge \
    && cmake -S /tmp/cfunge -B /tmp/cfunge/build -DCMAKE_BUILD_TYPE=Release \
    && cmake --build /tmp/cfunge/build -j \
    && install -m 755 /tmp/cfunge/build/cfunge /usr/local/bin/cfunge \
    && rm -rf /tmp/cfunge \
    && git clone --depth 1 https://github.com/TryItOnline/spl.git /tmp/spl2c \
    && make -C /tmp/spl2c CCFLAGS="-O2 -U_FORTIFY_SOURCE -D_FORTIFY_SOURCE=0" spl2c libspl.a \
    && install -m 755 /tmp/spl2c/spl2c /usr/local/bin/spl2c \
    && install -m 644 /tmp/spl2c/spl.h /usr/local/include/spl.h \
    && install -m 644 /tmp/spl2c/libspl.a /usr/local/lib/libspl.a \
    && rm -rf /tmp/spl2c \
    && git clone --depth 1 https://github.com/sungwoncho/goaheui.git /tmp/goaheui \
    && (cd /tmp/goaheui && go mod init goaheui && go build -o /usr/local/bin/goaheui .) \
    && rm -rf /tmp/goaheui \
    && git clone --depth 1 https://github.com/Siphalor/chef-rs.git /tmp/chef-rs \
    && cargo build --release --manifest-path /tmp/chef-rs/Cargo.toml \
    && install -m 755 /tmp/chef-rs/target/release/chef-rs /usr/local/bin/chef-rs \
    && rm -rf /tmp/chef-rs \
    && git clone --depth 1 https://github.com/SinaKhalili/Folders.py.git /tmp/folders-py \
    && pip3 install --break-system-packages /tmp/folders-py \
    && rm -rf /tmp/folders-py

RUN echo 'if [ -f /usr/local/etc/ydb_env_set ]; then . /usr/local/etc/ydb_env_set; fi' >> /root/.bashrc

WORKDIR /app/sha257sum
COPY . .

CMD ["bash"]
