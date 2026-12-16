#!/usr/bin/env bash
set -uo pipefail

cd "$(dirname "$0")/sha257"

STRING_EXPECTED="9ff58826adebeefe6377551831bd45896f940d828b37d5f04d79a6897e1b7382"
FILE_EXPECTED="03a66566cea01a239282ab1fa8f7cd5def0e6a471083b37cbf2f606c201d873e"
# these next two values are generated at runtime so no implementation can cheat and precompute the two above values
ANTICHEAT_INPUT=""
ANTICHEAT_EXPECTED=""

touch kevin

PASS=0; FAIL=0; SKIP=0
GRN='\033[0;32m'; RED='\033[0;31m'; YLW='\033[1;33m'; NC='\033[0m'

_ERR_FILE=$(mktemp)
trap 'rm -f "$_ERR_FILE"' EXIT

require() { command -v "$1" &>/dev/null; }
pass()     { printf "${GRN}PASS${NC}  %s\n" "$1"; ((PASS++)); }
skip() {
  # if MUST_RUN is set and this lang is in the list skip failure
  # but do not fret since CI sets MUST_RUN per OS so only truly expected langs are required
  if [[ -n "${MUST_RUN:-}" ]] && [[ ",$MUST_RUN," == *",$1,"* ]]; then
    printf "${RED}FAIL${NC}  %s (required on this OS but '%s' not found)\n" "$1" "$2"
    ((FAIL++))
  else
    printf "${YLW}SKIP${NC}  %s (%s not found)\n" "$1" "$2"
    ((SKIP++))
  fi
}
fail_err() {
  printf "${RED}FAIL${NC}  %s (%s)\n" "$1" "$2"
  if [ -n "${3:-}" ]; then
    printf '%s\n' "$3" | sed 's/^/       /'
  fi
  if [ -s "$_ERR_FILE" ]; then
    sed 's/^/       /' "$_ERR_FILE"
  fi
  : > "$_ERR_FILE"
  ((FAIL++))
}

check() {
  local lang=$1 s=$2 f=$3 x=$4
  local ok=1
  [ "$s" != "$STRING_EXPECTED" ] && ok=0
  [ "$f" != "$FILE_EXPECTED"   ] && ok=0
  [[ -n "$ANTICHEAT_EXPECTED" ]] && [ "$x" != "$ANTICHEAT_EXPECTED" ] && ok=0
  if [ "$ok" = "1" ]; then
    pass "$lang"
  else
    printf "${RED}FAIL${NC}  %s\n" "$lang"
    [ "$s" != "$STRING_EXPECTED" ] && printf "       string:     %s\n   (expected: %s)\n" "$s" "$STRING_EXPECTED"
    [ "$f" != "$FILE_EXPECTED"   ] && printf "       file:       %s\n   (expected: %s)\n" "$f" "$FILE_EXPECTED"
    [[ -n "$ANTICHEAT_EXPECTED" ]] && [ "$x" != "$ANTICHEAT_EXPECTED" ] && \
      printf "       anti-cheat: %s\n   (expected: %s)\n" "$x" "$ANTICHEAT_EXPECTED"
    ((FAIL++))
  fi
}

run_impl() {
  local lang=$1 cmd_s=$2 cmd_f=$3 cmd_x=${4:-} s f x=""
  s=$(eval "$cmd_s" 2>"$_ERR_FILE") || { fail_err "$lang" "run error" "$s"; return; }
  f=$(eval "$cmd_f" 2>"$_ERR_FILE") || { fail_err "$lang" "run error" "$f"; return; }
  [[ -n "$ANTICHEAT_EXPECTED" ]] && { x=$(eval "$cmd_x" 2>"$_ERR_FILE") || { fail_err "$lang" "run error" "$x"; return; }; }
  : > "$_ERR_FILE"
  check "$lang" "$s" "$f" "$x"
}

compiled() {
  local lang=$1
  eval "$2" 2>"$_ERR_FILE" || { fail_err "$lang" "compile error"; return; }
  run_impl "$lang" "$3" "$4" "${5:-}"
}

interp() {
  run_impl "$@"
}

# verify static vectors against python and then generate the random anti-cheat
if require python3; then
  py_s=$(python3 sha257sum.py kevin    2>/dev/null)
  py_f=$(python3 sha257sum.py -f kevin 2>/dev/null)
  if [ "$py_s" != "$STRING_EXPECTED" ] || [ "$py_f" != "$FILE_EXPECTED" ]; then
    printf "${RED}FATAL${NC}: hardcoded expected values don't match python reference (uh oh) test.sh may be corrupted\n"
    printf "  python string: %s\n" "$py_s"
    printf "  python file:   %s\n" "$py_f"
    rm -f kevin
    exit 2
  fi
  ANTICHEAT_INPUT=$(python3 -c "import random,string; print(''.join(random.choices(string.ascii_lowercase,k=16)))")
  ANTICHEAT_EXPECTED=$(python3 sha257sum.py "$ANTICHEAT_INPUT" 2>/dev/null)
  printf "anti-cheat input: %s  →  %s\n\n" "$ANTICHEAT_INPUT" "$ANTICHEAT_EXPECTED"
fi

# Optional ONLY_RUN filter (comma-separated list of language names, or "all")
should_run() {
  [[ -z "${ONLY_RUN:-}" || "${ONLY_RUN}" == "all" ]] && return 0
  [[ ",${ONLY_RUN}," == *",$1,"* ]]
}

# compiled
if should_run "c"; then
  if require gcc;      then compiled "c"       "gcc sha257sum.c -o _t"        "./_t kevin"  "./_t -f kevin"  './_t "$ANTICHEAT_INPUT"'; rm -f _t
                       else skip "c"       "gcc";       fi
fi
if should_run "c++"; then
  if require g++;      then compiled "c++"     "g++ sha257sum.cpp -o _t"      "./_t kevin"  "./_t -f kevin"  './_t "$ANTICHEAT_INPUT"'; rm -f _t
                       else skip "c++"     "g++";       fi
fi
if should_run "c++ template metaprogramming"; then
  if require g++; then
    _tmp_str()  { local h; h=$(printf '%s' "$1" | od -An -vtx1 | tr -d ' \t\n\r'); g++ -std=c++20 -ftemplate-depth=1024 -fconstexpr-ops-limit=100000000 -DINPUT_HEX="\"$h\"" sha257sum_tmp.cpp -o _t_tmp && ./_t_tmp; rm -f _t_tmp; }
    _tmp_file() { local h; h=$(od -An -vtx1 "$1" | tr -d ' \t\n\r'); g++ -std=c++20 -ftemplate-depth=1024 -fconstexpr-ops-limit=100000000 -DINPUT_HEX="\"$h\"" sha257sum_tmp.cpp -o _t_tmp && ./_t_tmp; rm -f _t_tmp; }
    interp "c++ template metaprogramming" "_tmp_str kevin" "_tmp_file kevin" '_tmp_str "$ANTICHEAT_INPUT"'
  else skip "c++ template metaprogramming" "g++"; fi
fi
if should_run "fortran"; then
  if require gfortran; then compiled "fortran" "gfortran sha257sum.f90 -o _t" "./_t kevin"  "./_t -f kevin"  './_t "$ANTICHEAT_INPUT"'; rm -f _t
                       else skip "fortran" "gfortran";  fi
fi
if should_run "rust"; then
  if require rustc;    then compiled "rust"    "rustc sha257sum.rs -o _t"     "./_t kevin"  "./_t -f kevin"  './_t "$ANTICHEAT_INPUT"'; rm -f _t
                       else skip "rust"    "rustc";     fi
fi
if should_run "swift"; then
  if require swiftc;   then compiled "swift"   "swiftc sha257sum.swift -o _t" "./_t kevin"  "./_t -f kevin"  './_t "$ANTICHEAT_INPUT"'; rm -f _t
                       else skip "swift"   "swiftc";    fi
fi
if should_run "haskell"; then
  if require ghc;      then compiled "haskell" "ghc sha257sum.hs -o _t -outputdir _ghc_$$" "./_t kevin" "./_t -f kevin" './_t "$ANTICHEAT_INPUT"'; rm -f _t; rm -rf "_ghc_$$"
                       else skip "haskell" "ghc";       fi
fi
if should_run "ada"; then
  if require gnatmake; then compiled "ada"     "gnatmake sha257sum.adb -o _t" "./_t kevin" "./_t -f kevin" './_t "$ANTICHEAT_INPUT"'; rm -f _t sha257sum.o sha257sum.ali
                       else skip "ada"     "gnatmake"; fi
fi
if should_run "cobol"; then
  if require cobc;     then compiled "cobol"   "cobc -x -F sha257sum.cob -o _t" "./_t kevin" "./_t -f kevin" './_t "$ANTICHEAT_INPUT"'; rm -f _t
                       else skip "cobol"   "cobc";      fi
fi
if should_run "d"; then
  if require gdc;      then compiled "d"       "gdc sha257sum.d -o _t"        "./_t kevin"  "./_t -f kevin"  './_t "$ANTICHEAT_INPUT"'; rm -f _t
                       else skip "d"       "gdc";       fi
fi
if should_run "zig"; then
  if require zig;      then compiled "zig"     "zig build-exe sha257sum.zig -femit-bin=_t -O ReleaseSafe" "./_t kevin" "./_t -f kevin" './_t "$ANTICHEAT_INPUT"'; rm -f _t
                       else skip "zig"     "zig";       fi
fi
if should_run "crystal"; then
  if require crystal;  then compiled "crystal" "crystal build sha257sum.cr -o _t" "./_t kevin" "./_t -f kevin" './_t "$ANTICHEAT_INPUT"'; rm -f _t
                       else skip "crystal" "crystal";   fi
fi
if should_run "nim"; then
  if require nim;      then compiled "nim"     "nim c -d:release --hints:off sha257sum.nim" "./sha257sum kevin" "./sha257sum -f kevin" './sha257sum "$ANTICHEAT_INPUT"'; rm -f sha257sum
                       else skip "nim"     "nim";       fi
fi
if should_run "pascal"; then
  if require fpc;      then compiled "pascal"  "fpc -O3 sha257sum.pas -o_t"   "./_t kevin"  "./_t -f kevin"  './_t "$ANTICHEAT_INPUT"'; rm -f _t sha257sum.o
                       else skip "pascal"  "fpc";       fi
fi
if should_run "x86 assembly"; then
  if [[ "$(uname -s)" == "Linux" && "$(uname -m)" == "x86_64" ]] && require nasm && require ld; then
    compiled "x86 assembly" "nasm -f elf64 sha257sum.asm -o _t.o && ld _t.o -o _t" "./_t kevin" "./_t -f kevin" './_t "$ANTICHEAT_INPUT"'
    rm -f _t _t.o
  else skip "x86 assembly" "nasm/ld (linux x86_64)"; fi
fi
if should_run "verilog"; then
  if require iverilog && require vvp; then
    compiled "verilog" "iverilog -o _t.vvp sha257sum.v" "vvp _t.vvp +INPUT=kevin" "vvp _t.vvp +FILE=kevin" 'vvp _t.vvp "+INPUT=$ANTICHEAT_INPUT"'
    rm -f _t.vvp
  else skip "verilog" "iverilog/vvp"; fi
fi
if should_run "ocaml"; then
  if require ocamlopt; then compiled "ocaml" "ocamlopt sha257sum.ml -o _t" "./_t kevin" "./_t -f kevin" './_t "$ANTICHEAT_INPUT"'; rm -f _t sha257sum.cmi sha257sum.cmx sha257sum.o
                       else skip "ocaml" "ocamlopt"; fi
fi
if should_run "vala"; then
  if require valac;    then compiled "vala"  "valac sha257sum.vala -o _t" "./_t kevin" "./_t -f kevin" './_t "$ANTICHEAT_INPUT"'; rm -f _t
                       else skip "vala"  "valac";    fi
fi
if should_run "llvm ir"; then
  if require clang;    then compiled "llvm ir" "clang -Wno-override-module sha257sum.ll -o _t" "./_t kevin" "./_t -f kevin" './_t "$ANTICHEAT_INPUT"'; rm -f _t _t.exe
                       else skip "llvm ir" "clang";  fi
fi
if should_run "vhdl"; then
  if require ghdl;     then compiled "vhdl" "ghdl -a sha257sum.vhd && ghdl -e sha257sum" "ghdl -r sha257sum -gINPUT=kevin" "ghdl -r sha257sum -gFILE_NAME=kevin" 'ghdl -r sha257sum "-gINPUT=$ANTICHEAT_INPUT"'; rm -f work-obj93.cf sha257sum sha257sum.o e~sha257sum.o
                       else skip "vhdl" "ghdl";      fi
fi
if should_run "risc-v assembly"; then
  if require riscv64-linux-gnu-as && require riscv64-linux-gnu-ld && require qemu-riscv64; then
    compiled "risc-v assembly" "riscv64-linux-gnu-as sha257sum.s -o _t.o && riscv64-linux-gnu-ld _t.o -o _t" "qemu-riscv64 ./_t kevin" "qemu-riscv64 ./_t -f kevin" 'qemu-riscv64 ./_t "$ANTICHEAT_INPUT"'
    rm -f _t _t.o
  else skip "risc-v assembly" "riscv64-linux-gnu-as/ld or qemu-riscv64"; fi
fi
if should_run "modula-2"; then
  if require gm2;      then compiled "modula-2" "gm2 -O2 sha257sum.mod -o _t" "./_t kevin" "./_t -f kevin" './_t "$ANTICHEAT_INPUT"'; rm -f _t
                       else skip "modula-2" "gm2";   fi
fi
if should_run "solidity"; then
  if require solc && require evm; then
    _evm_str()  { local h o i; h=$(printf '%s' "$1" | od -An -vtx1 | tr -d ' \t\n\r'); o=$(evm run --codefile _t.bin --input "$h" | tail -n 1 | tr -d '\r'); o="${o#0x}"; for ((i=0;i<${#o};i+=2)); do printf "\\x${o:i:2}"; done; }
    _evm_file() { local h o i; h=$(od -An -vtx1 "$1" | tr -d ' \t\n\r'); o=$(evm run --codefile _t.bin --input "$h" | tail -n 1 | tr -d '\r'); o="${o#0x}"; for ((i=0;i<${#o};i+=2)); do printf "\\x${o:i:2}"; done; }
    compiled "solidity" "solc --optimize --bin-runtime sha257sum.sol | tail -n 1 > _t.bin && [ -s _t.bin ]" "_evm_str kevin" "_evm_file kevin" '_evm_str "$ANTICHEAT_INPUT"'
    rm -f _t.bin
  else skip "solidity" "solc/evm"; fi
fi
if should_run "objective-c"; then
  if [[ "$(uname -s)" == "Darwin" ]] && require clang; then
    compiled "objective-c" "clang -framework Foundation sha257sum_objc.m -o _t" "./_t kevin" "./_t -f kevin" './_t "$ANTICHEAT_INPUT"'
    rm -f _t
  elif require gcc && require gnustep-config; then
    compiled "objective-c" 'gcc $(gnustep-config --objc-flags) sha257sum_objc.m -o _t $(gnustep-config --base-libs)' "./_t kevin" "./_t -f kevin" './_t "$ANTICHEAT_INPUT"'
    rm -f _t _t.d
  else skip "objective-c" "gobjc/gnustep-config or clang"; fi
fi
if should_run "standard ml"; then
  if require mlton;    then compiled "standard ml" "mlton -output _t sha257sum.sml" "./_t kevin" "./_t -f kevin" './_t "$ANTICHEAT_INPUT"'; rm -f _t
                       else skip "standard ml" "mlton"; fi
fi
if should_run "icon"; then
  if require icont;    then compiled "icon" "icont -s -o _t sha257sum.icn" "./_t kevin" "./_t -f kevin" './_t "$ANTICHEAT_INPUT"'; rm -f _t
                       else skip "icon" "icont"; fi
fi

# jvm
if should_run "java"; then
  if javac -version &>/dev/null; then
    compiled "java"   "javac sha257sum.java"                              "java sha257sum kevin"   "java sha257sum -f kevin"   'java sha257sum "$ANTICHEAT_INPUT"'
  else skip "java" "javac"; fi
fi

if should_run "kotlin"; then
  if require kotlinc; then
    compiled "kotlin" "kotlinc sha257sum.kt -include-runtime -d _t.jar"  "java -jar _t.jar kevin" "java -jar _t.jar -f kevin" 'java -jar _t.jar "$ANTICHEAT_INPUT"'
    rm -f _t.jar
  else skip "kotlin" "kotlinc"; fi
fi
if should_run "scala"; then
  if require scalac && require java; then
    _scala_lib="$(dirname "$(readlink -f "$(command -v scalac)")")/../lib/*"
    compiled "scala" "mkdir -p _t_scala && scalac -d _t_scala sha257sum.scala" "java -cp \"_t_scala:$_scala_lib\" sha257sum kevin" "java -cp \"_t_scala:$_scala_lib\" sha257sum -f kevin" 'java -cp "_t_scala:$_scala_lib" sha257sum "$ANTICHEAT_INPUT"'
    rm -rf _t_scala
  else skip "scala" "scalac/java"; fi
fi
if should_run "groovy"; then
  if require groovy; then interp "groovy" "groovy sha257sum.groovy kevin" "groovy sha257sum.groovy -f kevin" 'groovy sha257sum.groovy "$ANTICHEAT_INPUT"'
                     else skip "groovy" "groovy"; fi
fi
if should_run "jvm bytecode"; then
  if require jasmin && require java; then
    compiled "jvm bytecode" "mkdir -p _t_jasmin && jasmin -d _t_jasmin sha257sum.j" "java -cp _t_jasmin sha257sum kevin" "java -cp _t_jasmin sha257sum -f kevin" 'java -cp _t_jasmin sha257sum "$ANTICHEAT_INPUT"'
    rm -rf _t_jasmin
  else skip "jvm bytecode" "jasmin/java"; fi
fi

# interpreted
if should_run "go"; then
  if require go;     then interp "go"         "go run sha257sum.go kevin"               "go run sha257sum.go -f kevin"               'go run sha257sum.go "$ANTICHEAT_INPUT"'
                     else skip "go"         "go";      fi
fi
if should_run "node.js"; then
  if require node;   then interp "node.js"    "node sha257sum.js kevin"                 "node sha257sum.js -f kevin"                 'node sha257sum.js "$ANTICHEAT_INPUT"'
                     else skip "node.js"    "node";    fi
fi
if should_run "typescript"; then
  if require ts-node; then interp "typescript" "ts-node sha257sum.ts kevin"              "ts-node sha257sum.ts -f kevin"              'ts-node sha257sum.ts "$ANTICHEAT_INPUT"'
  elif require npx;   then interp "typescript" "npx --yes -p ts-node -p typescript@^5 ts-node sha257sum.ts kevin" "npx --yes -p ts-node -p typescript@^5 ts-node sha257sum.ts -f kevin" 'npx --yes -p ts-node -p typescript@^5 ts-node sha257sum.ts "$ANTICHEAT_INPUT"'
                      else skip "typescript" "ts-node or npx";  fi
fi
if should_run "coffeescript"; then
  if require coffee;  then interp "coffeescript" "coffee sha257sum.coffee kevin"         "coffee sha257sum.coffee -f kevin"           'coffee sha257sum.coffee "$ANTICHEAT_INPUT"'
                      else skip "coffeescript" "coffee"; fi
fi
if should_run "python"; then
  if require python3;then interp "python"     "python3 sha257sum.py kevin"              "python3 sha257sum.py -f kevin"              'python3 sha257sum.py "$ANTICHEAT_INPUT"'
                     else skip "python"     "python3"; fi
fi
if should_run "ruby"; then
  if require ruby;   then interp "ruby"       "ruby sha257sum.rb kevin"                 "ruby sha257sum.rb -f kevin"                 'ruby sha257sum.rb "$ANTICHEAT_INPUT"'
                     else skip "ruby"       "ruby";    fi
fi
if should_run "perl"; then
  if require perl;   then interp "perl"       "perl sha257sum.pl kevin"                 "perl sha257sum.pl -f kevin"                 'perl sha257sum.pl "$ANTICHEAT_INPUT"'
                     else skip "perl"       "perl";    fi
fi
if should_run "prolog"; then
  if require swipl;  then interp "prolog"     "swipl -q sha257sum.pro -- kevin"         "swipl -q sha257sum.pro -- -f kevin"         'swipl -q sha257sum.pro -- "$ANTICHEAT_INPUT"'
                     else skip "prolog"     "swipl";   fi
fi
if should_run "php"; then
  if require php;    then interp "php"        "php sha257sum.php kevin"                 "php sha257sum.php -f kevin"                 'php sha257sum.php "$ANTICHEAT_INPUT"'
                     else skip "php"        "php";     fi
fi
if should_run "lua"; then
  if require lua;      then interp "lua"      "lua sha257sum.lua kevin"                 "lua sha257sum.lua -f kevin"                 'lua sha257sum.lua "$ANTICHEAT_INPUT"'
  elif require lua5.4; then interp "lua"      "lua5.4 sha257sum.lua kevin"              "lua5.4 sha257sum.lua -f kevin"              'lua5.4 sha257sum.lua "$ANTICHEAT_INPUT"'
  elif require lua54;  then interp "lua"      "lua54 sha257sum.lua kevin"               "lua54 sha257sum.lua -f kevin"               'lua54 sha257sum.lua "$ANTICHEAT_INPUT"'
  elif require lua5.3; then interp "lua"      "lua5.3 sha257sum.lua kevin"              "lua5.3 sha257sum.lua -f kevin"              'lua5.3 sha257sum.lua "$ANTICHEAT_INPUT"'
  elif require lua53;  then interp "lua"      "lua53 sha257sum.lua kevin"               "lua53 sha257sum.lua -f kevin"               'lua53 sha257sum.lua "$ANTICHEAT_INPUT"'
                       else skip "lua"        "lua";     fi
fi
if should_run "julia"; then
  if require julia;  then interp "julia"      "julia sha257sum.jl kevin"                "julia sha257sum.jl -f kevin"                'julia sha257sum.jl "$ANTICHEAT_INPUT"'
                     else skip "julia"      "julia";   fi
fi
if should_run "common lisp"; then
  if require sbcl;   then interp "common lisp" "sbcl --script sha257sum.cl kevin"        "sbcl --script sha257sum.cl -f kevin"        'sbcl --script sha257sum.cl "$ANTICHEAT_INPUT"'
                     else skip "common lisp" "sbcl";    fi
fi
if should_run "elixir"; then
  if require elixir; then interp "elixir"     "elixir sha257sum.exs kevin"              "elixir sha257sum.exs -f kevin"              'elixir sha257sum.exs "$ANTICHEAT_INPUT"'
                     else skip "elixir"     "elixir";  fi
fi
if should_run "clojure"; then
  if require clojure;then interp "clojure"    "java -cp /usr/share/java/clojure.jar clojure.main sha257sum.clj kevin" "java -cp /usr/share/java/clojure.jar clojure.main sha257sum.clj -f kevin" 'java -cp /usr/share/java/clojure.jar clojure.main sha257sum.clj "$ANTICHEAT_INPUT"'
                     else skip "clojure"    "clojure"; fi
fi
if should_run "c#"; then
  if require dotnet; then
    echo '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><OutputType>Exe</OutputType><TargetFramework>net8.0</TargetFramework></PropertyGroup></Project>' > sha257sum.csproj
    interp "c#" "dotnet run -v q -- kevin" "dotnet run -v q -- -f kevin" 'dotnet run -v q -- "$ANTICHEAT_INPUT"'
    rm -f sha257sum.csproj
    rm -rf bin obj
  else skip "c#" "dotnet"; fi
fi
if should_run "f#"; then
  if require dotnet; then interp "f#" "DOTNET_NOLOGO=true dotnet fsi --exec sha257sum.fsx -- kevin" "DOTNET_NOLOGO=true dotnet fsi --exec sha257sum.fsx -- -f kevin" 'DOTNET_NOLOGO=true dotnet fsi --exec sha257sum.fsx -- "$ANTICHEAT_INPUT"'
                     else skip "f#" "dotnet"; fi
fi
if should_run "tcl"; then
  if require tclsh;     then interp "tcl" "tclsh sha257sum.tcl kevin"    "tclsh sha257sum.tcl -f kevin"    'tclsh sha257sum.tcl "$ANTICHEAT_INPUT"'
  elif require tclsh8.6; then interp "tcl" "tclsh8.6 sha257sum.tcl kevin" "tclsh8.6 sha257sum.tcl -f kevin" 'tclsh8.6 sha257sum.tcl "$ANTICHEAT_INPUT"'
                        else skip "tcl" "tclsh"; fi
fi
if should_run "basic"; then
  if require yabasic;   then interp "basic" "yabasic sha257sum.bas -- kevin" "yabasic sha257sum.bas -- -f kevin" 'yabasic sha257sum.bas -- "$ANTICHEAT_INPUT"'
                        else skip "basic" "yabasic"; fi
fi
if should_run "forth"; then
  if require gforth;    then interp "forth" "gforth sha257sum.fs kevin" "gforth sha257sum.fs -f kevin" 'gforth sha257sum.fs "$ANTICHEAT_INPUT"'
                        else skip "forth" "gforth"; fi
fi
if should_run "scheme"; then
  if require guile;     then interp "scheme" "guile --no-auto-compile sha257sum.scm kevin" "guile --no-auto-compile sha257sum.scm -f kevin" 'guile --no-auto-compile sha257sum.scm "$ANTICHEAT_INPUT"'
                        else skip "scheme" "guile"; fi
fi
if should_run "erlang"; then
  if require escript;   then interp "erlang" "escript sha257sum.erl kevin" "escript sha257sum.erl -f kevin" 'escript sha257sum.erl "$ANTICHEAT_INPUT"'
                        else skip "erlang" "escript"; fi
fi
if should_run "jq"; then
  if require jq;        then interp "jq" "jq -rn --arg input kevin -f sha257sum.jq" "jq -rn --rawfile input kevin -f sha257sum.jq" 'jq -rn --arg input "$ANTICHEAT_INPUT" -f sha257sum.jq'
                        else skip "jq" "jq"; fi
fi
if should_run "sqlite"; then
  if require sqlite3;   then interp "sqlite" "sqlite3 :memory: -cmd \".param init\" -cmd \".param set :mode 'str'\" -cmd \".param set :arg 'kevin'\" \".read sha257sum.sql\"" "sqlite3 :memory: -cmd \".param init\" -cmd \".param set :mode 'file'\" -cmd \".param set :arg 'kevin'\" \".read sha257sum.sql\"" 'sqlite3 :memory: -cmd ".param init" -cmd ".param set :mode '\''str'\''" -cmd ".param set :arg '\''$ANTICHEAT_INPUT'\''" ".read sha257sum.sql"'
                        else skip "sqlite" "sqlite3"; fi
fi
if should_run "postscript"; then
  if require gs;           then interp "postscript" "gs -q -dNOSAFER -dNODISPLAY -- sha257sum.ps kevin" "gs -q -dNOSAFER -dNODISPLAY -- sha257sum.ps -f kevin" 'gs -q -dNOSAFER -dNODISPLAY -- sha257sum.ps "$ANTICHEAT_INPUT"'
  elif require gswin64c;   then interp "postscript" "gswin64c -q -dNOSAFER -dNODISPLAY -- sha257sum.ps kevin" "gswin64c -q -dNOSAFER -dNODISPLAY -- sha257sum.ps -f kevin" 'gswin64c -q -dNOSAFER -dNODISPLAY -- sha257sum.ps "$ANTICHEAT_INPUT"'
                           else skip "postscript" "gs"; fi
fi
if should_run "webassembly"; then
  if require wasmtime;  then interp "webassembly" "wasmtime --dir=. sha257sum.wat kevin" "wasmtime --dir=. sha257sum.wat -f kevin" 'wasmtime --dir=. sha257sum.wat "$ANTICHEAT_INPUT"'
                        else skip "webassembly" "wasmtime"; fi
fi
if should_run "algol 68"; then
  if require a68g;      then interp "algol 68" "a68g --script sha257sum.a68 kevin" "a68g --script sha257sum.a68 -f kevin" 'a68g --script sha257sum.a68 "$ANTICHEAT_INPUT"'; rm -f .Random.seed
                        else skip "algol 68" "a68g"; fi
fi
if should_run "rexx"; then
  if require regina;    then interp "rexx" "regina ./sha257sum.rexx kevin" "regina ./sha257sum.rexx -f kevin" 'regina ./sha257sum.rexx "$ANTICHEAT_INPUT"'
                        else skip "rexx" "regina"; fi
fi
if should_run "smalltalk"; then
  PHARO_IMG="${PHARO_IMAGE:-/opt/pharo/Pharo.image}"
  if require pharo && [[ -f "$PHARO_IMG" ]]; then
    interp "smalltalk" "pharo --headless \"$PHARO_IMG\" st --quit sha257sum.st kevin" "pharo --headless \"$PHARO_IMG\" st --quit sha257sum.st -- -f kevin" 'pharo --headless "$PHARO_IMG" st --quit sha257sum.st "$ANTICHEAT_INPUT"'
  else skip "smalltalk" "pharo"; fi
fi
if should_run "emacs lisp"; then
  if require emacs;     then interp "emacs lisp" "emacs -Q --batch --script sha257sum.el -- kevin" "emacs -Q --batch --script sha257sum.el -- -f kevin" 'emacs -Q --batch --script sha257sum.el -- "$ANTICHEAT_INPUT"'
                        else skip "emacs lisp" "emacs"; fi
fi
if should_run "vimscript"; then
  if require vim;       then interp "vimscript" "vim --clean -Es -S sha257sum.vim -- kevin" "vim --clean -Es -S sha257sum.vim -- -f kevin" 'vim --clean -Es -S sha257sum.vim -- "$ANTICHEAT_INPUT"'
                        else skip "vimscript" "vim"; fi
fi
if should_run "cmake"; then
  if require cmake;     then interp "cmake" "cmake -DINPUT=kevin -P sha257sum.cmake 2>&1" "cmake -DFILE=kevin -P sha257sum.cmake 2>&1" 'cmake -DINPUT="$ANTICHEAT_INPUT" -P sha257sum.cmake 2>&1'
                        else skip "cmake" "cmake"; fi
fi
if should_run "m4"; then
  if require m4;        then interp "m4" 'm4 -DINPUT_HEX="$(printf "%s" "kevin" | od -An -vtx1 | tr -d " \n")" sha257sum.m4' 'm4 -DINPUT_HEX="$(od -An -vtx1 kevin | tr -d " \n")" sha257sum.m4' 'm4 -DINPUT_HEX="$(printf "%s" "$ANTICHEAT_INPUT" | od -An -vtx1 | tr -d " \n")" sha257sum.m4'
                        else skip "m4" "m4"; fi
fi
if should_run "dc"; then
  if require dc;        then interp "dc" "(printf '%s' kevin | od -An -vtu1 | awk '{for(i=1;i<=NF;i++) print \$i}'; echo 256) | dc sha257sum.dc" "(od -An -vtu1 kevin | awk '{for(i=1;i<=NF;i++) print \$i}'; echo 256) | dc sha257sum.dc" '(printf "%s" "$ANTICHEAT_INPUT" | od -An -vtu1 | awk "{for(i=1;i<=NF;i++) print \$i}"; echo 256) | dc sha257sum.dc'
                        else skip "dc" "dc"; fi
fi
if should_run "groff"; then
  if require troff;     then interp "groff" 'troff -z -dINPUT_HEX="$(printf "%s" "kevin" | od -An -vtx1 | tr -d " \n")" sha257sum.roff 2>&1' 'troff -z -dINPUT_HEX="$(od -An -vtx1 kevin | tr -d " \n")" sha257sum.roff 2>&1' 'troff -z -dINPUT_HEX="$(printf "%s" "$ANTICHEAT_INPUT" | od -An -vtx1 | tr -d " \n")" sha257sum.roff 2>&1'
                        else skip "groff" "troff"; fi
fi
if should_run "gdb"; then
  if require gdb; then
    _gdb_str()  { local h; h=$(printf '%s' "$1" | od -An -vtx1 | tr -d ' \t\n\r'); printf 'set $in_hex = "%s"\n' "$h" > _gdb_in.gdb; gdb -batch -nx -x _gdb_in.gdb -x sha257sum.gdb; }
    _gdb_file() { local h; h=$(od -An -vtx1 "$1" | tr -d ' \t\n\r'); printf 'set $in_hex = "%s"\n' "$h" > _gdb_in.gdb; gdb -batch -nx -x _gdb_in.gdb -x sha257sum.gdb; }
    interp "gdb" "_gdb_str kevin" "_gdb_file kevin" '_gdb_str "$ANTICHEAT_INPUT"'
    rm -f _gdb_in.gdb
  else skip "gdb" "gdb"; fi
fi
if should_run "intercal"; then
  if require ick; then
    _ick_dir="_ick_$$"
    mkdir -p "$_ick_dir/_bin" && cp sha257sum.i "$_ick_dir/sha257sum_ick.i"
    _real_gcc=$(command -v gcc)
    printf '#!/bin/sh\nexec "%s" -std=gnu17 "$@"\n' "$_real_gcc" > "$_ick_dir/_bin/gcc"
    chmod +x "$_ick_dir/_bin/gcc"
    compiled "intercal" "(cd \"$_ick_dir\" && PATH=\"\$PWD/_bin:\$PATH\" CC=\"\$PWD/_bin/gcc\" ick -b sha257sum_ick.i && test -x sha257sum_ick)" "printf '%s' kevin | \"./$_ick_dir/sha257sum_ick\"" "\"./$_ick_dir/sha257sum_ick\" < kevin" 'printf "%s" "$ANTICHEAT_INPUT" | "./'"$_ick_dir"'/sha257sum_ick"'
    rm -rf "$_ick_dir"
  else skip "intercal" "ick"; fi
fi
if should_run "brainfuck"; then
  if require beef;      then interp "brainfuck" "printf '%s' kevin | beef sha257sum.bf" "beef sha257sum.bf < kevin" 'printf "%s" "$ANTICHEAT_INPUT" | beef sha257sum.bf'
                        else skip "brainfuck" "beef"; fi
fi
if should_run "inform 6"; then
  _dfrotz=$(command -v dfrotz 2>/dev/null || { [ -x /usr/games/dfrotz ] && echo /usr/games/dfrotz; } || true)
  if require inform6 && [ -n "$_dfrotz" ]; then
    _inf_str()  { local h; h=$(printf '%s' "$1" | od -An -vtx1 | tr -d ' \t\n\r'); printf '%s\n' "$h" | "$_dfrotz" -p -m -w 100 _sha257_inf.z5 | grep -Eo '^[0-9a-f]{64}$' | tail -n 1; }
    _inf_file() { local h; h=$(od -An -vtx1 "$1" | tr -d ' \t\n\r'); printf '%s\n' "$h" | "$_dfrotz" -p -m -w 100 _sha257_inf.z5 | grep -Eo '^[0-9a-f]{64}$' | tail -n 1; }
    compiled "inform 6" "inform6 -v5 sha257sum.inf _sha257_inf.z5 >/dev/null" "_inf_str kevin" "_inf_file kevin" '_inf_str "$ANTICHEAT_INPUT"'
    rm -f _sha257_inf.z5
  else skip "inform 6" "inform6 or dfrotz"; fi
fi
if should_run "s390x assembly"; then
  if require s390x-linux-gnu-as && require s390x-linux-gnu-ld && require qemu-s390x; then
    compiled "s390x assembly" "s390x-linux-gnu-as sha257sum_s390x.s -o _sha257_s390x.o && s390x-linux-gnu-ld _sha257_s390x.o -o _sha257_s390x" "qemu-s390x ./_sha257_s390x kevin" "qemu-s390x ./_sha257_s390x -f kevin" 'qemu-s390x ./_sha257_s390x "$ANTICHEAT_INPUT"'
    rm -f _sha257_s390x.o _sha257_s390x
  else skip "s390x assembly" "s390x-linux-gnu-as/ld or qemu-s390x"; fi
fi
if should_run "m68k assembly"; then
  if require m68k-linux-gnu-as && require m68k-linux-gnu-ld && require qemu-m68k; then
    compiled "m68k assembly" "m68k-linux-gnu-as sha257sum_m68k.s -o _sha257_m68k.o && m68k-linux-gnu-ld _sha257_m68k.o -o _sha257_m68k" "qemu-m68k ./_sha257_m68k kevin" "qemu-m68k ./_sha257_m68k -f kevin" 'qemu-m68k ./_sha257_m68k "$ANTICHEAT_INPUT"'
    rm -f _sha257_m68k.o _sha257_m68k
  else skip "m68k assembly" "m68k-linux-gnu-as/ld or qemu-m68k"; fi
fi
if should_run "sh-4 assembly"; then
  if require sh4-linux-gnu-as && require sh4-linux-gnu-ld && require qemu-sh4; then
    compiled "sh-4 assembly" "sh4-linux-gnu-as sha257sum_sh4.s -o _sha257_sh4.o && sh4-linux-gnu-ld _sha257_sh4.o -o _sha257_sh4" "qemu-sh4 ./_sha257_sh4 kevin" "qemu-sh4 ./_sha257_sh4 -f kevin" 'qemu-sh4 ./_sha257_sh4 "$ANTICHEAT_INPUT"'
    rm -f _sha257_sh4.o _sha257_sh4
  else skip "sh-4 assembly" "sh4-linux-gnu-as/ld or qemu-sh4"; fi
fi
if should_run "mips32 assembly"; then
  if require mips-linux-gnu-as && require mips-linux-gnu-ld && require qemu-mips; then
    compiled "mips32 assembly" "mips-linux-gnu-as -mips32 sha257sum_mips.s -o _sha257_mips.o && mips-linux-gnu-ld _sha257_mips.o -o _sha257_mips" "qemu-mips ./_sha257_mips kevin" "qemu-mips ./_sha257_mips -f kevin" 'qemu-mips ./_sha257_mips "$ANTICHEAT_INPUT"'
    rm -f _sha257_mips.o _sha257_mips
  else skip "mips32 assembly" "mips-linux-gnu-as/ld or qemu-mips"; fi
fi
if should_run "c preprocessor"; then
  if require gcc; then
    _cpp_str()  { local h; h=$(printf '%s' "$1" | od -An -vtx1 | tr -d ' \t\n\r' | sed 's/./&,/g; s/,$//'); gcc -E -P -ftrack-macro-expansion=0 -DINPUT_NIBBLES="$h" sha257sum.h | tr -d ' \t\n\r'; }
    _cpp_file() { local h; h=$(od -An -vtx1 "$1" | tr -d ' \t\n\r' | sed 's/./&,/g; s/,$//'); gcc -E -P -ftrack-macro-expansion=0 -DINPUT_NIBBLES="$h" sha257sum.h | tr -d ' \t\n\r'; }
    interp "c preprocessor" "_cpp_str kevin" "_cpp_file kevin" '_cpp_str "$ANTICHEAT_INPUT"'
  else skip "c preprocessor" "gcc"; fi
fi
if should_run "gnu make"; then
  if require make; then
    _mk_str()  { local h; h=$(printf '%s' "$1" | od -An -vtx1 | tr -d ' \t\n\r'); make -s -f sha257sum.mk INPUT_HEX="$h"; }
    _mk_file() { local h; h=$(od -An -vtx1 "$1" | tr -d ' \t\n\r'); make -s -f sha257sum.mk INPUT_HEX="$h"; }
    interp "gnu make" "_mk_str kevin" "_mk_file kevin" '_mk_str "$ANTICHEAT_INPUT"'
  else skip "gnu make" "make"; fi
fi
if should_run "tex"; then
  if require tex; then
    _tex_str()  { local h; h=$(printf '%s' "$1" | od -An -vtx1 | tr -d ' \t\n\r'); tex -interaction=nonstopmode "\def\inputhex{$h}\input sha257sum.tex" | grep -Eo '^[0-9a-f]{64}$' | tail -n 1; rm -f sha257sum.log texput.log; }
    _tex_file() { local h; h=$(od -An -vtx1 "$1" | tr -d ' \t\n\r'); tex -interaction=nonstopmode "\def\inputhex{$h}\input sha257sum.tex" | grep -Eo '^[0-9a-f]{64}$' | tail -n 1; rm -f sha257sum.log texput.log; }
    interp "tex" "_tex_str kevin" "_tex_file kevin" '_tex_str "$ANTICHEAT_INPUT"'
  else skip "tex" "tex"; fi
fi
if should_run "sendmail rulesets"; then
  _sendmail=$(command -v sendmail 2>/dev/null || { [ -x /usr/sbin/sendmail ] && echo /usr/sbin/sendmail; } || true)
  if [ -n "$_sendmail" ]; then
    _sm_str()  { local b; b=$(printf '%s' "$1" | od -An -vtu1 | tr -s ' \t\n\r' ' ' | sed 's/^ //; s/ $//'); printf 'sha257 START %s\n' "$b" | "$_sendmail" -bt -C sha257sum.cf 2>&1 | sed -n 's/^sha257[[:space:]]*returns:[[:space:]]*//p' | tr -d ' '; }
    _sm_file() { local b; b=$(od -An -vtu1 "$1" | tr -s ' \t\n\r' ' ' | sed 's/^ //; s/ $//'); printf 'sha257 START %s\n' "$b" | "$_sendmail" -bt -C sha257sum.cf 2>&1 | sed -n 's/^sha257[[:space:]]*returns:[[:space:]]*//p' | tr -d ' '; }
    interp "sendmail rulesets" "_sm_str kevin" "_sm_file kevin" '_sm_str "$ANTICHEAT_INPUT"'
  else skip "sendmail rulesets" "sendmail"; fi
fi
if should_run "pov-ray"; then
  if require povray; then
    _pov_str()  { local h; h=$(printf '%s' "$1" | od -An -vtx1 | tr -d ' \t\n\r'); printf '#declare INPUT_HEX = "%s";\n' "$h" > _pov_in.inc; povray +Isha257sum.pov +W1 +H1 -D -F +GD_pov_out.txt >/dev/null 2>&1 && cat _pov_out.txt; }
    _pov_file() { local h; h=$(od -An -vtx1 "$1" | tr -d ' \t\n\r'); printf '#declare INPUT_HEX = "%s";\n' "$h" > _pov_in.inc; povray +Isha257sum.pov +W1 +H1 -D -F +GD_pov_out.txt >/dev/null 2>&1 && cat _pov_out.txt; }
    interp "pov-ray" "_pov_str kevin" "_pov_file kevin" '_pov_str "$ANTICHEAT_INPUT"'
    rm -f _pov_in.inc _pov_out.txt
  else skip "pov-ray" "povray"; fi
fi
if should_run "csound"; then
  if require csound; then
    _csd_str()  { local h; h=$(printf '%s' "$1" | od -An -vtx1 | tr -d ' \t\n\r'); csound -n -m0 -d --omacro:INPUT_HEX="$h" sha257sum.csd 2>&1 | grep -Eo '[0-9a-f]{64}' | tail -n 1; }
    _csd_file() { local h; h=$(od -An -vtx1 "$1" | tr -d ' \t\n\r'); csound -n -m0 -d --omacro:INPUT_HEX="$h" sha257sum.csd 2>&1 | grep -Eo '[0-9a-f]{64}' | tail -n 1; }
    interp "csound" "_csd_str kevin" "_csd_file kevin" '_csd_str "$ANTICHEAT_INPUT"'
  else skip "csound" "csound"; fi
fi
if should_run "clips"; then
  if require clips; then
    _clp_str()  { local h; h=$(printf '%s' "$1" | od -An -vtx1 | tr -d ' \t\n\r'); printf '(load "sha257sum.clp")\n(reset)\n(assert (input-hex "%s"))\n(run)\n(exit)\n' "$h" | clips 2>&1 | grep -Eo '[0-9a-f]{64}' | tail -n 1; }
    _clp_file() { local h; h=$(od -An -vtx1 "$1" | tr -d ' \t\n\r'); printf '(load "sha257sum.clp")\n(reset)\n(assert (input-hex "%s"))\n(run)\n(exit)\n' "$h" | clips 2>&1 | grep -Eo '[0-9a-f]{64}' | tail -n 1; }
    interp "clips" "_clp_str kevin" "_clp_file kevin" '_clp_str "$ANTICHEAT_INPUT"'
  else skip "clips" "clips"; fi
fi
if should_run "unlambda"; then
  if require unlambda && require python3; then
    _unl_run() {
      python3 -c '
import sys
P = "``s``s`ks``s`kk``s`ks``s`k`sik`kk"
N = "`k``si`ki"
C = "``s``s`ks``s`kk``s`ks``s`k`s`ks``s`k`s``s`ksk``s`kkk`k``s`kkk"
bit = lambda b: "k" if b else "`ki"
nib = lambda v: f"``{P}``{P}{bit((v>>3)&1)}{bit((v>>2)&1)}``{P}{bit((v>>1)&1)}{bit(v&1)}"
byt = lambda v: f"``{P}{nib((v>>4)&15)}{nib(v&15)}"
data = open(sys.argv[2], "rb").read() if sys.argv[1] == "-f" else sys.argv[2].encode()
r = N
for b in reversed(data):
    r = f"``{C}{byt(b)}{r}"
with open("_sha257_unl.unl", "w") as out:
    out.write("`" + open("sha257sum.unl").read() + r)
' "$1" "$2" && unlambda _sha257_unl.unl
    }
    interp "unlambda" "_unl_run -s kevin" "_unl_run -f kevin" '_unl_run -s "$ANTICHEAT_INPUT"'
    rm -f _sha257_unl.unl
  else skip "unlambda" "unlambda"; fi
fi
if should_run "dogescript"; then
  if require dogescript && require node; then
    compiled "dogescript" "dogescript sha257sum.djs > _t_djs.js" "node _t_djs.js kevin" "node _t_djs.js -f kevin" 'node _t_djs.js "$ANTICHEAT_INPUT"'
    rm -f _t_djs.js
  else skip "dogescript" "dogescript/node"; fi
fi
if should_run "lolcode"; then
  if require lci; then
    _lol_str()  { local h; h=$(printf '%s' "$1" | od -An -vtx1 | tr -d ' \t\n\r'); printf '%s\n' "$h" | lci sha257sum.lol; }
    _lol_file() { local h; h=$(od -An -vtx1 "$1" | tr -d ' \t\n\r'); printf '%s\n' "$h" | lci sha257sum.lol; }
    interp "lolcode" "_lol_str kevin" "_lol_file kevin" '_lol_str "$ANTICHEAT_INPUT"'
  else skip "lolcode" "lci"; fi
fi
if should_run "emojicode"; then
  if require emojicodec; then
    compiled "emojicode" "emojicodec sha257sum.emojic -o _t_emoji" "./_t_emoji kevin" "./_t_emoji -f kevin" './_t_emoji "$ANTICHEAT_INPUT"'
    rm -f _t_emoji _t_emoji.o sha257sum.o
  else skip "emojicode" "emojicodec"; fi
fi
if should_run "jsfuck"; then
  if require node; then
    interp "jsfuck" "node sha257sum.jsfuck kevin" "node sha257sum.jsfuck -f kevin" 'node sha257sum.jsfuck "$ANTICHEAT_INPUT"'
  else skip "jsfuck" "node"; fi
fi
if should_run "whitespace"; then
  if require wspace; then
    _ws_str()  { local h; h=$(printf '%s' "$1" | od -An -vtx1 | tr -d ' \t\n\r'); printf '%s\n' "$h" | wspace sha257sum.ws; }
    _ws_file() { local h; h=$(od -An -vtx1 "$1" | tr -d ' \t\n\r'); printf '%s\n' "$h" | wspace sha257sum.ws; }
    interp "whitespace" "_ws_str kevin" "_ws_file kevin" '_ws_str "$ANTICHEAT_INPUT"'
  else skip "whitespace" "wspace"; fi
fi
if should_run "piet"; then
  if require npiet; then
    _piet_str()  { local h; h=$(printf '%s' "$1" | od -An -vtx1 | tr -d ' \t\n\r'); printf '%s\n' "$h" | npiet -q sha257sum.png; }
    _piet_file() { local h; h=$(od -An -vtx1 "$1" | tr -d ' \t\n\r'); printf '%s\n' "$h" | npiet -q sha257sum.png; }
    interp "piet" "_piet_str kevin" "_piet_file kevin" '_piet_str "$ANTICHEAT_INPUT"'
  else skip "piet" "npiet"; fi
fi
if should_run "befunge"; then
  if require cfunge; then
    _b98_str()  { local h; h=$(printf '%s' "$1" | od -An -vtx1 | tr -d ' \t\n\r'); printf '%s\n' "$h" | cfunge sha257sum.b98; }
    _b98_file() { local h; h=$(od -An -vtx1 "$1" | tr -d ' \t\n\r'); printf '%s\n' "$h" | cfunge sha257sum.b98; }
    interp "befunge" "_b98_str kevin" "_b98_file kevin" '_b98_str "$ANTICHEAT_INPUT"'
  else skip "befunge" "cfunge"; fi
fi
if should_run "shakespeare"; then
  if require spl2c && require gcc; then
    _spl_str()  { local h; h=$(printf '%s' "$1" | od -An -vtx1 | tr -d ' \t\n\r'); printf '%s\n' "$h" | ./_t_spl; }
    _spl_file() { local h; h=$(od -An -vtx1 "$1" | tr -d ' \t\n\r'); printf '%s\n' "$h" | ./_t_spl; }
    compiled "shakespeare" "spl2c < sha257sum.spl > _t_spl.c && gcc -O2 -fcommon _t_spl.c -lspl -lm -o _t_spl" "_spl_str kevin" "_spl_file kevin" '_spl_str "$ANTICHEAT_INPUT"'
    rm -f _t_spl _t_spl.c
  else skip "shakespeare" "spl2c/gcc"; fi
fi
if should_run "aheui"; then
  if require goaheui; then
    _aheui_str()  { local h; h=$(printf '%s' "$1" | od -An -vtx1 | tr -d ' \t\n\r'); printf '%s\n' "$h" | goaheui sha257sum.aheui; }
    _aheui_file() { local h; h=$(od -An -vtx1 "$1" | tr -d ' \t\n\r'); printf '%s\n' "$h" | goaheui sha257sum.aheui; }
    interp "aheui" "_aheui_str kevin" "_aheui_file kevin" '_aheui_str "$ANTICHEAT_INPUT"'
  else skip "aheui" "goaheui"; fi
fi
if should_run "chef"; then
  if require chef-rs; then
    _chef_str()  { local b n; b=$(printf '%s' "$1" | od -An -vtu1 | tr -s ' ' '\n' | sed '/^$/d'); n=$(printf '%s' "$1" | wc -c); { printf '%s\n' "$n"; if [ -n "$b" ]; then printf '%s\n' "$b"; fi; } | chef-rs sha257sum.chef | grep -Eo '^[0-9a-f]{64}$' | tail -n 1; }
    _chef_file() { local b n; b=$(od -An -vtu1 "$1" | tr -s ' ' '\n' | sed '/^$/d'); n=$(wc -c < "$1" | tr -d ' '); { printf '%s\n' "$n"; if [ -n "$b" ]; then printf '%s\n' "$b"; fi; } | chef-rs sha257sum.chef | grep -Eo '^[0-9a-f]{64}$' | tail -n 1; }
    interp "chef" "_chef_str kevin" "_chef_file kevin" '_chef_str "$ANTICHEAT_INPUT"'
  else skip "chef" "chef-rs"; fi
fi
if should_run "folders"; then
  if require Folders; then
    _fld_dir="_fld_$$"
    mkdir -p "$_fld_dir" && tar -xzf sha257sum.folders.tar.gz -C "$_fld_dir"
    _fld_str()  { local b n; b=$(printf '%s' "$1" | od -An -vtu1 | tr -s ' ' '\n' | sed '/^$/d'); n=$(printf '%s' "$1" | wc -c); { printf '%s\n' "$n"; if [ -n "$b" ]; then printf '%s\n' "$b"; fi; } | Folders "$_fld_dir/sha257sum_folders"; }
    _fld_file() { local b n; b=$(od -An -vtu1 "$1" | tr -s ' ' '\n' | sed '/^$/d'); n=$(wc -c < "$1" | tr -d ' '); { printf '%s\n' "$n"; if [ -n "$b" ]; then printf '%s\n' "$b"; fi; } | Folders "$_fld_dir/sha257sum_folders"; }
    interp "folders" "_fld_str kevin" "_fld_file kevin" '_fld_str "$ANTICHEAT_INPUT"'
    rm -rf "$_fld_dir"
  else skip "folders" "Folders"; fi
fi
if should_run "openscad"; then
  if require openscad; then
    _scad_str()  { local h; h=$(printf '%s' "$1" | od -An -vtx1 | tr -d ' \t\n\r'); openscad --export-format echo -o - -D "input_hex=\"$h\"" sha257sum.scad 2>&1 | grep -Eo '[0-9a-f]{64}' | tail -n 1; }
    _scad_file() { local h; h=$(od -An -vtx1 "$1" | tr -d ' \t\n\r'); openscad --export-format echo -o - -D "input_hex=\"$h\"" sha257sum.scad 2>&1 | grep -Eo '[0-9a-f]{64}' | tail -n 1; }
    interp "openscad" "_scad_str kevin" "_scad_file kevin" '_scad_str "$ANTICHEAT_INPUT"'
  else skip "openscad" "openscad"; fi
fi
if should_run "rockstar"; then
  if require rockstar; then
    _rock_str()  { local h; h=$(printf '%s' "$1" | od -An -vtx1 | tr -d ' \t\n\r'); printf '%s\n' "$h" | rockstar sha257sum.rock; }
    _rock_file() { local h; h=$(od -An -vtx1 "$1" | tr -d ' \t\n\r'); printf '%s\n' "$h" | rockstar sha257sum.rock; }
    interp "rockstar" "_rock_str kevin" "_rock_file kevin" '_rock_str "$ANTICHEAT_INPUT"'
  else skip "rockstar" "rockstar"; fi
fi
if should_run "arnoldc"; then
  if require arnoldc && require java; then
    _ac_dir="_ac_$$"
    mkdir -p "$_ac_dir" && cp sha257sum.arnoldc "$_ac_dir/sha257sum.arnoldc"
    _ac_str()  { local n b; n=$(printf '%s' "$1" | wc -c); b=$(printf '%s' "$1" | od -An -vtu1 | tr -s ' ' '\n' | sed '/^$/d'); { printf '%-8192s' "$n"; for v in $b; do printf '%-8192s' "$v"; done; } | java -cp "$_ac_dir" sha257sum | tr -d '\r\n'; }
    _ac_file() { local n b; n=$(wc -c < "$1" | tr -d ' '); b=$(od -An -vtu1 "$1" | tr -s ' ' '\n' | sed '/^$/d'); { printf '%-8192s' "$n"; for v in $b; do printf '%-8192s' "$v"; done; } | java -cp "$_ac_dir" sha257sum | tr -d '\r\n'; }
    compiled "arnoldc" "(cd \"$_ac_dir\" && arnoldc sha257sum.arnoldc)" "_ac_str kevin" "_ac_file kevin" '_ac_str "$ANTICHEAT_INPUT"'
    rm -rf "$_ac_dir"
  else skip "arnoldc" "arnoldc/java"; fi
fi
if should_run "fim++"; then
  if require fim; then
    _fim_str()  { local h; h=$(printf '%s' "$1" | od -An -vtx1 | tr -d ' \t\n\r'); printf '%s\n' "$h" | fim sha257sum.fim; }
    _fim_file() { local h; h=$(od -An -vtx1 "$1" | tr -d ' \t\n\r'); printf '%s\n' "$h" | fim sha257sum.fim; }
    interp "fim++" "_fim_str kevin" "_fim_file kevin" '_fim_str "$ANTICHEAT_INPUT"'
  else skip "fim++" "fim"; fi
fi
if should_run "r"; then
  if require Rscript; then interp "r"      "Rscript sha257sum.r kevin"      "Rscript sha257sum.r -f kevin"      'Rscript sha257sum.r "$ANTICHEAT_INPUT"'
                      else skip "r"      "Rscript"; fi
fi
if should_run "dart"; then
  if require dart;    then interp "dart"   "dart run sha257sum.dart kevin"  "dart run sha257sum.dart -f kevin"  'dart run sha257sum.dart "$ANTICHEAT_INPUT"'
                      else skip "dart"   "dart"; fi
fi
if should_run "racket"; then
  if require racket;  then interp "racket" "racket sha257sum.rkt kevin"     "racket sha257sum.rkt -f kevin"     'racket sha257sum.rkt "$ANTICHEAT_INPUT"'
                      else skip "racket" "racket"; fi
fi
if should_run "haxe"; then
  if require haxe;    then interp "haxe"   "haxe --run Sha257sum kevin"     "haxe --run Sha257sum -f kevin"     'haxe --run Sha257sum "$ANTICHEAT_INPUT"'
                      else skip "haxe"   "haxe"; fi
fi
if should_run "raku"; then
  if require raku;    then interp "raku"   "raku sha257sum.raku kevin"      "raku sha257sum.raku -f kevin"      'raku sha257sum.raku "$ANTICHEAT_INPUT"'
                      else skip "raku"   "raku"; fi
fi
if should_run "xslt"; then
  if require xsltproc; then
    _xsl_str()  { local h; h=$(printf '%s' "$1" | od -An -vtx1 | tr -d ' \t\n\r'); xsltproc --stringparam input_hex "$h" sha257sum.xsl sha257sum.xsl; }
    _xsl_file() { local h; h=$(od -An -vtx1 "$1" | tr -d ' \t\n\r'); xsltproc --stringparam input_hex "$h" sha257sum.xsl sha257sum.xsl; }
    interp "xslt" "_xsl_str kevin" "_xsl_file kevin" '_xsl_str "$ANTICHEAT_INPUT"'
  else skip "xslt" "xsltproc"; fi
fi
if should_run "graphviz gvpr"; then
  if require gvpr; then
    _gvpr_str()  { local h; h=$(printf '%s' "$1" | od -An -vtx1 | tr -d ' \t\n\r'); gvpr -f sha257sum.gvpr -a "$h"; }
    _gvpr_file() { local h; h=$(od -An -vtx1 "$1" | tr -d ' \t\n\r'); gvpr -f sha257sum.gvpr -a "$h"; }
    interp "graphviz gvpr" "_gvpr_str kevin" "_gvpr_file kevin" '_gvpr_str "$ANTICHEAT_INPUT"'
  else skip "graphviz gvpr" "gvpr"; fi
fi
if should_run "smt-lib2"; then
  if require z3 && require python3; then
    _smt_run() {
      python3 -c '
import sys, subprocess, re
data = open(sys.argv[2], "rb").read() if sys.argv[1] == "-f" else sys.argv[2].encode()
pad_zeros = (55 - (len(data) % 64) + 64) % 64
msg = data + b"\x80" + b"\x00" * pad_zeros + (len(data) * 8).to_bytes(8, "big")
expr = "H_INIT"
for off in range(0, len(msg), 64):
    expr = f"(sha256_block {expr} #x{msg[off:off+64].hex()})"
q = open("sha257sum.smt2").read() + f"\n(declare-const out (_ BitVec 256))\n(assert (= out (sha257_rounds 0 {expr})))\n(check-sat)\n(get-value (out))\n"
out = subprocess.check_output(["z3", "-in"], input=q, text=True)
print(re.search(r"#x([0-9a-f]{64})", out).group(1))
' "$1" "$2"
    }
    interp "smt-lib2" "_smt_run -s kevin" "_smt_run -f kevin" '_smt_run -s "$ANTICHEAT_INPUT"'
  else skip "smt-lib2" "z3"; fi
fi
if should_run "answer set programming"; then
  if require clingo && require python3; then
    _asp_run() {
      python3 -c '
import sys, subprocess, re
data = open(sys.argv[2], "rb").read() if sys.argv[1] == "-f" else sys.argv[2].encode()
facts = f"in_len({len(data)}). " + " ".join(f"in_byte({i},{b})." for i, b in enumerate(data)) + "\n"
res = subprocess.run(["clingo", "sha257sum.lp", "-"], input=facts, text=True, capture_output=True)
d = {int(p): int(v) for p, v in re.findall(r"out\((\d+),(\d+)\)", res.stdout)}
print("".join("0123456789abcdef"[d[i]] for i in range(64)))
' "$1" "$2"
    }
    interp "answer set programming" "_asp_run -s kevin" "_asp_run -f kevin" '_asp_run -s "$ANTICHEAT_INPUT"'
  else skip "answer set programming" "clingo"; fi
fi

# shell
if should_run "bash/awk"; then
  if require bash && require awk; then
    interp "bash/awk" "bash sha257sum.sh kevin" "bash sha257sum.sh -f kevin" 'bash sha257sum.sh "$ANTICHEAT_INPUT"'
  else skip "bash/awk" "bash or awk"; fi
fi

if should_run "sed"; then
  if require sed;  then interp "sed"        "./sha257sum.sed kevin"                       "./sha257sum.sed -f kevin"                      './sha257sum.sed "$ANTICHEAT_INPUT"'
                   else skip "sed"        "sed";     fi
fi

if should_run "ksh"; then
  if require ksh;  then interp "ksh"        "ksh sha257sum.ksh kevin"                     "ksh sha257sum.ksh -f kevin"                    'ksh sha257sum.ksh "$ANTICHEAT_INPUT"'
                   else skip "ksh"        "ksh";     fi
fi
if should_run "fish"; then
  if require fish; then interp "fish"       "fish sha257sum.fish kevin"                   "fish sha257sum.fish -f kevin"                  'fish sha257sum.fish "$ANTICHEAT_INPUT"'
                   else skip "fish"       "fish";    fi
fi
if should_run "powershell"; then
  if require pwsh; then interp "powershell" "pwsh -File sha257sum.ps1 -InputString kevin"  "pwsh -File sha257sum.ps1 -InputString kevin -IsFile" 'pwsh -File sha257sum.ps1 -InputString "$ANTICHEAT_INPUT"'
                   else skip "powershell" "pwsh";    fi
fi

# exotic
if should_run "mumps"; then
  if require mumps;  then
      if mumps -version 2>&1 | grep -iq "YottaDB\|GT.M"; then
          if [ -z "${ydb_routines:-}" ] && [ -f /usr/local/etc/ydb_env_set ]; then
              set +u
              . /usr/local/etc/ydb_env_set
              set -u
          fi
          export ydb_routines=".(.) ${ydb_routines:-}"
      fi
      interp "mumps"  "mumps -run sha257sum kevin"  "mumps -run sha257sum -f kevin"  'mumps -run sha257sum "$ANTICHEAT_INPUT"'
  else skip "mumps"  "mumps";  fi
fi

if should_run "matlab" || should_run "octave"; then
  if require matlab; then
      interp "matlab" \
          "matlab -batch \"sha257sum_matlab('kevin')\" | tail -1" \
          "matlab -batch \"sha257sum_matlab('kevin', true)\" | tail -1" \
          'matlab -batch "sha257sum_matlab('"'"'$ANTICHEAT_INPUT'"'"')" | tail -1'
  elif require octave; then
      interp "octave" \
          "octave --quiet --eval \"sha257sum_matlab('kevin')\"" \
          "octave --quiet --eval \"sha257sum_matlab('kevin', true)\"" \
          'octave --quiet --eval "sha257sum_matlab('"'"'$ANTICHEAT_INPUT'"'"')"'
  else skip "matlab" "matlab or octave"; fi
fi

echo ""
printf "results: ${GRN}%d passed${NC}  ${RED}%d failed${NC}  ${YLW}%d skipped${NC}\n" $PASS $FAIL $SKIP
rm -f kevin
[ "$FAIL" -eq 0 ]
