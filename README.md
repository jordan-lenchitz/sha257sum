### https://sha257sum.website

like `sha256sum` but not quite! a totally normal completely necessary cli tool that starts off standard sha-256 and then subjects your input to 35 sequential rounds of cryptographic torment to arbitrarily boost the number lines of code :)
## how it works
we start with a standard, manually coded sha-256 compression function which handles the initial hashing. the data is then passed through 35 `super stupid processing blocks` which each
- sha-256 hash the current buffer
- reverse the last 8 characters of the resulting hex digest 
- convert the modified hex string to bytes and interleave sequentially with one of ten massive absurdly named salt blocks

after surviving 35 rounds of this recursive salt-interleaved nightmare the final buffer is hashed one last time, the last 8 characters are reversed again, and the final hex string is returned to the user!

## howto port
we are porting `sha257sum` to as many languages as possible and would love your help
- find an open issue
- work on your port (see an example in `sha257/` for the logic)
- write a test
- make a pull request
- ???
- non-profit } foss actually :) {

## ports and howto (run)
**note: all source code is located in the `sha257/` directory of this repo**
`cd sha257` then sudo
- **ada**: `gnatmake sha257sum.adb -o sha257sum && ./sha257sum "kevin"`
- **algol 68**: `a68g --script sha257sum.a68 "kevin"` or `a68g --script sha257sum.a68 -f kevin`
- **bash and awk**: `./sha257sum.sh "kevin"` or `./sha257sum.sh -f kevin`
- **basic**: `yabasic sha257sum.bas -- "kevin"` or `yabasic sha257sum.bas -- -f kevin`
- **brainfuck**: `printf '%s' "kevin" | beef sha257sum.bf` or `beef sha257sum.bf < kevin`
- **c**: `gcc sha257sum.c -o sha257sum && ./sha257sum "kevin"`
- **c++**: `g++ sha257sum.cpp -o sha257sum && ./sha257sum "kevin"`
- **clips**: `printf '(load "sha257sum.clp")\n(reset)\n(assert (input-hex "6b6576696e"))\n(run)\n(exit)\n' | clips`
- **clojure**: `java -cp /usr/share/java/clojure.jar clojure.main sha257sum.clj "kevin"`
- **cmake**: `cmake -DINPUT="kevin" -P sha257sum.cmake` or `cmake -DFILE=kevin -P sha257sum.cmake`
- **coffeescript**: `coffee sha257sum.coffee "kevin"` or `coffee sha257sum.coffee -f kevin`
- **common lisp**: `sbcl --script sha257sum.cl "kevin"`
- **crystal**: `crystal build sha257sum.cr -o sha257sum && ./sha257sum "kevin"`
- **csound**: `csound -n -m0 -d --omacro:INPUT_HEX="6b6576696e" sha257sum.csd`
- **c#**: `dotnet run --project sha257sum.cs "kevin"`
- **cobol**: `cobc -x sha257sum.cob -o sha257sum "kevin"`
- **d**: `gdc sha257sum.d -o sha257sum && ./sha257sum "kevin"`
- **dc**: `(printf '%s' "kevin" | od -An -vtu1; echo 256) | dc sha257sum.dc` or `(od -An -vtu1 kevin; echo 256) | dc sha257sum.dc`
- **elixir**: `elixir sha257sum.exs "kevin"`
- **emacs lisp**: `emacs -Q --batch --script sha257sum.el -- "kevin"` or `emacs -Q --batch --script sha257sum.el -- -f kevin`
- **erlang**: `escript sha257sum.erl "kevin"` or `escript sha257sum.erl -f kevin`
- **f#**: `dotnet fsi sha257sum.fsx -- "kevin"` or `dotnet fsi sha257sum.fsx -- -f kevin`
- **fish**: `fish sha257sum.fish "kevin"` or `fish sha257sum.fish -f kevin`
- **forth**: `gforth sha257sum.fs "kevin"` or `gforth sha257sum.fs -f kevin`
- **fortran**: `gfortran sha257sum.f90 -o sha257sum "kevin"`
- **gdb script**: `gdb -batch -nx -ex 'set $in_hex = "6b6576696e"' -x sha257sum.gdb`
- **go**: `go run sha257sum.go "kevin"`
- **groff**: `troff -z -dINPUT_HEX="6b6576696e" sha257sum.roff 2>&1`
- **haskell**: `ghc sha257sum.hs -o sha257sum && ./sha257sum "kevin"`
- **ibm z (s390x) assembly**: `s390x-linux-gnu-as sha257sum_s390x.s -o sha257sum_s390x.o && s390x-linux-gnu-ld sha257sum_s390x.o -o sha257sum_s390x && qemu-s390x ./sha257sum_s390x "kevin"` or `qemu-s390x ./sha257sum_s390x -f kevin`
- **inform 6**: `inform6 -v5 sha257sum.inf sha257sum.z5 && printf '%s\n' "6b6576696e" | /usr/games/dfrotz -p -m -w 100 sha257sum.z5`
- **intercal**: `cp sha257sum.i /tmp/s.i && (cd /tmp && ick -b s.i) && printf '%s' "kevin" | /tmp/s`
- **java**: `javac sha257sum.java && java sha257sum "kevin"`
- **jq**: `jq -rn --arg input "kevin" -f sha257sum.jq` or `jq -rn --rawfile input kevin -f sha257sum.jq`
- **julia**: `julia sha257sum.jl "kevin"`
- **ksh**: `ksh sha257sum.ksh "kevin"` or `ksh sha257sum.ksh -f kevin`
- **kotlin**: `kotlinc sha257sum.kt -include-runtime -d sha257sum.jar && java -jar sha257sum.jar "kevin"`
- **llvm ir**: `clang -Wno-override-module sha257sum.ll -o sha257sum && ./sha257sum "kevin"` or `./sha257sum -f kevin`
- **lua**: `./sha257sum.lua "kevin"`
- **m4**: `m4 -DINPUT_HEX="6b6576696e" sha257sum.m4` or `m4 -DINPUT="kevin" sha257sum.m4`
- **matlab**: `sha257sum_matlab('kevin')` or `sha257sum_matlab('kevin', true)`
- **modula-2**: `gm2 -O2 sha257sum.mod -o sha257sum && ./sha257sum "kevin"` or `./sha257sum -f kevin`
- **mumps**: `mumps -run sha257sum "kevin"` or `mumps -run sha257sum -f kevin`
- **nim**: `nim c -d:release sha257sum.nim && ./sha257sum "kevin"`
- **node.js**: `node sha257sum.js "kevin"`
- **ocaml**: `ocamlopt sha257sum.ml -o sha257sum && ./sha257sum "kevin"` or `./sha257sum -f kevin`
- **pascal**: `fpc -O3 sha257sum.pas && ./sha257sum "kevin"`
- **perl**: `./sha257sum.pl "kevin"`
- **php**: `php sha257sum.php "kevin"`
- **postscript**: `gs -q -dNOSAFER -dNODISPLAY -- sha257sum.ps "kevin"` or `gs -q -dNOSAFER -dNODISPLAY -- sha257sum.ps -f kevin`
- **pov-ray sdl**: `printf '#declare INPUT_HEX = "6b6576696e";\n' > _pov_in.inc && povray +Isha257sum.pov +W1 +H1 -D -F +GD_pov_out.txt && cat _pov_out.txt`
- **powershell**: `pwsh -File sha257sum.ps1 -InputString "kevin"` or `pwsh -File sha257sum.ps1 -InputString kevin -IsFile`
- **prolog**: `swipl -q sha257sum.pro -- "kevin"` or `swipl -q sha257sum.pro -- -f kevin`
- **python**: `./sha257sum.py "kevin"` or `./sha257sum.py -f kevin`
- **rexx**: `regina ./sha257sum.rexx "kevin"` or `regina ./sha257sum.rexx -f kevin`
- **risc-v assembly**: `riscv64-linux-gnu-as sha257sum.s -o sha257sum.o && riscv64-linux-gnu-ld sha257sum.o -o sha257sum && qemu-riscv64 ./sha257sum "kevin"` or `qemu-riscv64 ./sha257sum -f kevin`
- **ruby**: `ruby sha257sum.rb "kevin"`
- **rust**: `rustc sha257sum.rs -o sha257sum && ./sha257sum "kevin"`
- **scheme**: `guile --no-auto-compile sha257sum.scm "kevin"` or `guile --no-auto-compile sha257sum.scm -f kevin`
- **sed**: `./sha257sum.sed "kevin"` or `./sha257sum.sed -f kevin`
- **smalltalk**: `pharo --headless /opt/pharo/Pharo.image st --quit sha257sum.st "kevin"` or `pharo --headless /opt/pharo/Pharo.image st --quit sha257sum.st -- -f kevin`
- **solidity**: `solc --optimize --bin-runtime sha257sum.sol | tail -n 1 > sha257sum.bin && evm run --codefile sha257sum.bin --input "$(printf '%s' "kevin" | od -An -vtx1 | tr -d ' \n')" | tail -n 1 | sed 's/^0x//' | xxd -r -p`
- **sql (sqlite)**: `sqlite3 :memory: -cmd ".param init" -cmd ".param set :mode 'str'" -cmd ".param set :arg 'kevin'" ".read sha257sum.sql"` or `:mode 'file'`
- **swift**: `swiftc sha257sum.swift -o sha257sum && ./sha257sum "kevin"`
- **tcl**: `tclsh sha257sum.tcl "kevin"` or `tclsh sha257sum.tcl -f kevin`
- **typescript**: `npx ts-node sha257sum.ts "kevin"`
- **unlambda**: `ONLY_RUN="unlambda" bash ../test.sh` (pure SKI combinator function in `sha257sum.unl` applied to Scott-encoded input bytes and run with `unlambda`)
- **vala**: `valac sha257sum.vala -o sha257sum && ./sha257sum "kevin"` or `./sha257sum -f kevin`
- **verilog**: `iverilog -o sha257sum.vvp sha257sum.v && vvp sha257sum.vvp +INPUT=kevin` or `vvp sha257sum.vvp +FILE=kevin`
- **vhdl**: `ghdl -a sha257sum.vhd && ghdl -e sha257sum && ghdl -r sha257sum -gINPUT=kevin` or `ghdl -r sha257sum -gFILE_NAME=kevin`
- **vimscript**: `vim --clean -Es -S sha257sum.vim -- "kevin"` or `vim --clean -Es -S sha257sum.vim -- -f kevin`
- **webassembly (wat)**: `wasmtime --dir=. sha257sum.wat "kevin"` or `wasmtime --dir=. sha257sum.wat -f kevin`
- **x86 assembly**: `nasm -f elf64 sha257sum.asm -o sha257sum.o && ld sha257sum.o -o sha257sum && ./sha257sum "kevin"` or `./sha257sum -f kevin`
- **zig**: `zig build-exe sha257sum.zig -O ReleaseSafe && ./sha257sum "kevin"`

## usage example: an empty file named kevin
`cd sha257 && ./sha257sum.py -f kevin`

`03a66566cea01a239282ab1fa8f7cd5def0e6a471083b37cbf2f606c201d873e`
## usage example: the string "kevin"
`cd sha257 && ./sha257sum.py "kevin"`

`9ff58826adebeefe6377551831bd45896f940d828b37d5f04d79a6897e1b7382`
