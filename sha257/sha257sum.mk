# Pure GNU Make implementation of sha257sum (zero $(shell) calls).
# Uses 8-nibble word representation with O(1) lookup tables for 32-bit
# modular addition, bitwise ops, and arbitrary bit rotations/shifts.
#
# Usage:
#   make -s -f sha257sum.mk INPUT_HEX=6b6576696e
#   make -s -f sha257sum.mk INPUT_HEX="$(od -An -vtx1 kevin | tr -d ' \t\n\r')"

.PHONY: all

# --- Hex digits and lookup tables (all pure GNU Make, no $(shell)) ---
HEX := 0 1 2 3 4 5 6 7 8 9 a b c d e f

# Bitwise NOT (4-bit)
N_0:=f
N_1:=e
N_2:=d
N_3:=c
N_4:=b
N_5:=a
N_6:=9
N_7:=8
N_8:=7
N_9:=6
N_a:=5
N_b:=4
N_c:=3
N_d:=2
N_e:=1
N_f:=0

# Bitwise XOR (4-bit, 16x16 table)
_XOR_0 := 0 1 2 3 4 5 6 7 8 9 a b c d e f
_XOR_1 := 1 0 3 2 5 4 7 6 9 8 b a d c f e
_XOR_2 := 2 3 0 1 6 7 4 5 a b 8 9 e f c d
_XOR_3 := 3 2 1 0 7 6 5 4 b a 9 8 f e d c
_XOR_4 := 4 5 6 7 0 1 2 3 c d e f 8 9 a b
_XOR_5 := 5 4 7 6 1 0 3 2 d c f e 9 8 b a
_XOR_6 := 6 7 4 5 2 3 0 1 e f c d a b 8 9
_XOR_7 := 7 6 5 4 3 2 1 0 f e d c b a 9 8
_XOR_8 := 8 9 a b c d e f 0 1 2 3 4 5 6 7
_XOR_9 := 9 8 b a d c f e 1 0 3 2 5 4 7 6
_XOR_a := a b 8 9 e f c d 2 3 0 1 6 7 4 5
_XOR_b := b a 9 8 f e d c 3 2 1 0 7 6 5 4
_XOR_c := c d e f 8 9 a b 4 5 6 7 0 1 2 3
_XOR_d := d c f e 9 8 b a 5 4 7 6 1 0 3 2
_XOR_e := e f c d a b 8 9 6 7 4 5 2 3 0 1
_XOR_f := f e d c b a 9 8 7 6 5 4 3 2 1 0

# Bitwise AND (4-bit, 16x16 table)
_AND_0 := 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
_AND_1 := 0 1 0 1 0 1 0 1 0 1 0 1 0 1 0 1
_AND_2 := 0 0 2 2 0 0 2 2 0 0 2 2 0 0 2 2
_AND_3 := 0 1 2 3 0 1 2 3 0 1 2 3 0 1 2 3
_AND_4 := 0 0 0 0 4 4 4 4 0 0 0 0 4 4 4 4
_AND_5 := 0 1 0 1 4 5 4 5 0 1 0 1 4 5 4 5
_AND_6 := 0 0 2 2 4 4 6 6 0 0 2 2 4 4 6 6
_AND_7 := 0 1 2 3 4 5 6 7 0 1 2 3 4 5 6 7
_AND_8 := 0 0 0 0 0 0 0 0 8 8 8 8 8 8 8 8
_AND_9 := 0 1 0 1 0 1 0 1 8 9 8 9 8 9 8 9
_AND_a := 0 0 2 2 0 0 2 2 8 8 a a 8 8 a a
_AND_b := 0 1 2 3 0 1 2 3 8 9 a b 8 9 a b
_AND_c := 0 0 0 0 4 4 4 4 8 8 8 8 c c c c
_AND_d := 0 1 0 1 4 5 4 5 8 9 8 9 c d c d
_AND_e := 0 0 2 2 4 4 6 6 8 8 a a c c e e
_AND_f := 0 1 2 3 4 5 6 7 8 9 a b c d e f

# 4-bit Add with carry-in 0: sum and carry-out
_A0_0 := 0 1 2 3 4 5 6 7 8 9 a b c d e f
_A0_1 := 1 2 3 4 5 6 7 8 9 a b c d e f 0
_A0_2 := 2 3 4 5 6 7 8 9 a b c d e f 0 1
_A0_3 := 3 4 5 6 7 8 9 a b c d e f 0 1 2
_A0_4 := 4 5 6 7 8 9 a b c d e f 0 1 2 3
_A0_5 := 5 6 7 8 9 a b c d e f 0 1 2 3 4
_A0_6 := 6 7 8 9 a b c d e f 0 1 2 3 4 5
_A0_7 := 7 8 9 a b c d e f 0 1 2 3 4 5 6
_A0_8 := 8 9 a b c d e f 0 1 2 3 4 5 6 7
_A0_9 := 9 a b c d e f 0 1 2 3 4 5 6 7 8
_A0_a := a b c d e f 0 1 2 3 4 5 6 7 8 9
_A0_b := b c d e f 0 1 2 3 4 5 6 7 8 9 a
_A0_c := c d e f 0 1 2 3 4 5 6 7 8 9 a b
_A0_d := d e f 0 1 2 3 4 5 6 7 8 9 a b c
_A0_e := e f 0 1 2 3 4 5 6 7 8 9 a b c d
_A0_f := f 0 1 2 3 4 5 6 7 8 9 a b c d e

_C0_0 := 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
_C0_1 := 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 1
_C0_2 := 0 0 0 0 0 0 0 0 0 0 0 0 0 0 1 1
_C0_3 := 0 0 0 0 0 0 0 0 0 0 0 0 0 1 1 1
_C0_4 := 0 0 0 0 0 0 0 0 0 0 0 0 1 1 1 1
_C0_5 := 0 0 0 0 0 0 0 0 0 0 0 1 1 1 1 1
_C0_6 := 0 0 0 0 0 0 0 0 0 0 1 1 1 1 1 1
_C0_7 := 0 0 0 0 0 0 0 0 0 1 1 1 1 1 1 1
_C0_8 := 0 0 0 0 0 0 0 0 1 1 1 1 1 1 1 1
_C0_9 := 0 0 0 0 0 0 0 1 1 1 1 1 1 1 1 1
_C0_a := 0 0 0 0 0 0 1 1 1 1 1 1 1 1 1 1
_C0_b := 0 0 0 0 0 1 1 1 1 1 1 1 1 1 1 1
_C0_c := 0 0 0 0 1 1 1 1 1 1 1 1 1 1 1 1
_C0_d := 0 0 0 1 1 1 1 1 1 1 1 1 1 1 1 1
_C0_e := 0 0 1 1 1 1 1 1 1 1 1 1 1 1 1 1
_C0_f := 0 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1

# 4-bit Add with carry-in 1: sum and carry-out
_A1_0 := 1 2 3 4 5 6 7 8 9 a b c d e f 0
_A1_1 := 2 3 4 5 6 7 8 9 a b c d e f 0 1
_A1_2 := 3 4 5 6 7 8 9 a b c d e f 0 1 2
_A1_3 := 4 5 6 7 8 9 a b c d e f 0 1 2 3
_A1_4 := 5 6 7 8 9 a b c d e f 0 1 2 3 4
_A1_5 := 6 7 8 9 a b c d e f 0 1 2 3 4 5
_A1_6 := 7 8 9 a b c d e f 0 1 2 3 4 5 6
_A1_7 := 8 9 a b c d e f 0 1 2 3 4 5 6 7
_A1_8 := 9 a b c d e f 0 1 2 3 4 5 6 7 8
_A1_9 := a b c d e f 0 1 2 3 4 5 6 7 8 9
_A1_a := b c d e f 0 1 2 3 4 5 6 7 8 9 a
_A1_b := c d e f 0 1 2 3 4 5 6 7 8 9 a b
_A1_c := d e f 0 1 2 3 4 5 6 7 8 9 a b c
_A1_d := e f 0 1 2 3 4 5 6 7 8 9 a b c d
_A1_e := f 0 1 2 3 4 5 6 7 8 9 a b c d e
_A1_f := 0 1 2 3 4 5 6 7 8 9 a b c d e f

_C1_0 := 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 1
_C1_1 := 0 0 0 0 0 0 0 0 0 0 0 0 0 0 1 1
_C1_2 := 0 0 0 0 0 0 0 0 0 0 0 0 0 1 1 1
_C1_3 := 0 0 0 0 0 0 0 0 0 0 0 0 1 1 1 1
_C1_4 := 0 0 0 0 0 0 0 0 0 0 0 1 1 1 1 1
_C1_5 := 0 0 0 0 0 0 0 0 0 0 1 1 1 1 1 1
_C1_6 := 0 0 0 0 0 0 0 0 0 1 1 1 1 1 1 1
_C1_7 := 0 0 0 0 0 0 0 0 1 1 1 1 1 1 1 1
_C1_8 := 0 0 0 0 0 0 0 1 1 1 1 1 1 1 1 1
_C1_9 := 0 0 0 0 0 0 1 1 1 1 1 1 1 1 1 1
_C1_a := 0 0 0 0 0 1 1 1 1 1 1 1 1 1 1 1
_C1_b := 0 0 0 0 1 1 1 1 1 1 1 1 1 1 1 1
_C1_c := 0 0 0 1 1 1 1 1 1 1 1 1 1 1 1 1
_C1_d := 0 0 1 1 1 1 1 1 1 1 1 1 1 1 1 1
_C1_e := 0 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1
_C1_f := 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1

# Sub-nibble right shifts: Rk(prev, curr) = ((prev << (4-k)) | (curr >> k)) & 0xf
_SHR1_0:=0
_SHR1_1:=0
_SHR1_2:=1
_SHR1_3:=1
_SHR1_4:=2
_SHR1_5:=2
_SHR1_6:=3
_SHR1_7:=3
_SHR1_8:=4
_SHR1_9:=4
_SHR1_a:=5
_SHR1_b:=5
_SHR1_c:=6
_SHR1_d:=6
_SHR1_e:=7
_SHR1_f:=7

_SHR2_0:=0
_SHR2_1:=0
_SHR2_2:=0
_SHR2_3:=0
_SHR2_4:=1
_SHR2_5:=1
_SHR2_6:=1
_SHR2_7:=1
_SHR2_8:=2
_SHR2_9:=2
_SHR2_a:=2
_SHR2_b:=2
_SHR2_c:=3
_SHR2_d:=3
_SHR2_e:=3
_SHR2_f:=3

_SHR3_0:=0
_SHR3_1:=0
_SHR3_2:=0
_SHR3_3:=0
_SHR3_4:=0
_SHR3_5:=0
_SHR3_6:=0
_SHR3_7:=0
_SHR3_8:=1
_SHR3_9:=1
_SHR3_a:=1
_SHR3_b:=1
_SHR3_c:=1
_SHR3_d:=1
_SHR3_e:=1
_SHR3_f:=1

_SHL1_0:=0
_SHL1_1:=2
_SHL1_2:=4
_SHL1_3:=6
_SHL1_4:=8
_SHL1_5:=a
_SHL1_6:=c
_SHL1_7:=e
_SHL1_8:=0
_SHL1_9:=2
_SHL1_a:=4
_SHL1_b:=6
_SHL1_c:=8
_SHL1_d:=a
_SHL1_e:=c
_SHL1_f:=e

_SHL2_0:=0
_SHL2_1:=4
_SHL2_2:=8
_SHL2_3:=c
_SHL2_4:=0
_SHL2_5:=4
_SHL2_6:=8
_SHL2_7:=c
_SHL2_8:=0
_SHL2_9:=4
_SHL2_a:=8
_SHL2_b:=c
_SHL2_c:=0
_SHL2_d:=4
_SHL2_e:=8
_SHL2_f:=c

_SHL3_0:=0
_SHL3_1:=8
_SHL3_2:=0
_SHL3_3:=8
_SHL3_4:=0
_SHL3_5:=8
_SHL3_6:=0
_SHL3_7:=8
_SHL3_8:=0
_SHL3_9:=8
_SHL3_a:=0
_SHL3_b:=8
_SHL3_c:=0
_SHL3_d:=8
_SHL3_e:=0
_SHL3_f:=8

# Expand 2D lookup tables X_a_b, A_a_b, A0_a_b, C0_a_b, A1_a_b, C1_a_b, R1_p_c, R2_p_c, R3_p_c
_IDX := 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16
$(foreach a,$(HEX),$(foreach i,$(_IDX),\
  $(eval _b := $(word $(i),$(HEX)))\
  $(eval X_$(a)_$(_b) := $(word $(i),$(_XOR_$(a))))\
  $(eval A_$(a)_$(_b) := $(word $(i),$(_AND_$(a))))\
  $(eval A0_$(a)_$(_b) := $(word $(i),$(_A0_$(a))))\
  $(eval C0_$(a)_$(_b) := $(word $(i),$(_C0_$(a))))\
  $(eval A1_$(a)_$(_b) := $(word $(i),$(_A1_$(a))))\
  $(eval C1_$(a)_$(_b) := $(word $(i),$(_C1_$(a))))\
))
$(foreach p,$(HEX),$(foreach c,$(HEX),\
  $(eval R1_$(p)_$(c) := $(X_$(_SHL3_$(p))_$(_SHR1_$(c))))\
  $(eval R2_$(p)_$(c) := $(X_$(_SHL2_$(p))_$(_SHR2_$(c))))\
  $(eval R3_$(p)_$(c) := $(X_$(_SHL1_$(p))_$(_SHR3_$(c))))\
))

# ASCII hex of lowercase hex digits ('0'..'9' -> 3 0..3 9, 'a'..'f' -> 6 1..6 6)
ASC_0:=3 0
ASC_1:=3 1
ASC_2:=3 2
ASC_3:=3 3
ASC_4:=3 4
ASC_5:=3 5
ASC_6:=3 6
ASC_7:=3 7
ASC_8:=3 8
ASC_9:=3 9
ASC_a:=6 1
ASC_b:=6 2
ASC_c:=6 3
ASC_d:=6 4
ASC_e:=6 5
ASC_f:=6 6

# --- 32-bit word operations (words are 8 space-separated nibbles: w1 w2 w3 w4 w5 w6 w7 w8) ---
# ADD32(a, b): ripple-carry across 8 nibbles
define _ADD32_IMPL
$(eval _c7:=$(C0_$(word 8,$1)_$(word 8,$2)))\
$(eval _c6:=$(C$(_c7)_$(word 7,$1)_$(word 7,$2)))\
$(eval _c5:=$(C$(_c6)_$(word 6,$1)_$(word 6,$2)))\
$(eval _c4:=$(C$(_c5)_$(word 5,$1)_$(word 5,$2)))\
$(eval _c3:=$(C$(_c4)_$(word 4,$1)_$(word 4,$2)))\
$(eval _c2:=$(C$(_c3)_$(word 3,$1)_$(word 3,$2)))\
$(eval _c1:=$(C$(_c2)_$(word 2,$1)_$(word 2,$2)))\
$(A$(_c1)_$(word 1,$1)_$(word 1,$2)) $(A$(_c2)_$(word 2,$1)_$(word 2,$2)) $(A$(_c3)_$(word 3,$1)_$(word 3,$2)) $(A$(_c4)_$(word 4,$1)_$(word 4,$2)) $(A$(_c5)_$(word 5,$1)_$(word 5,$2)) $(A$(_c6)_$(word 6,$1)_$(word 6,$2)) $(A$(_c7)_$(word 7,$1)_$(word 7,$2)) $(A0_$(word 8,$1)_$(word 8,$2))
endef
ADD32 = $(strip $(call _ADD32_IMPL,$1,$2))

XOR32 = $(X_$(word 1,$1)_$(word 1,$2)) $(X_$(word 2,$1)_$(word 2,$2)) $(X_$(word 3,$1)_$(word 3,$2)) $(X_$(word 4,$1)_$(word 4,$2)) $(X_$(word 5,$1)_$(word 5,$2)) $(X_$(word 6,$1)_$(word 6,$2)) $(X_$(word 7,$1)_$(word 7,$2)) $(X_$(word 8,$1)_$(word 8,$2))

CH32 = $(X_$(A_$(word 1,$1)_$(word 1,$2))_$(A_$(N_$(word 1,$1))_$(word 1,$3))) $(X_$(A_$(word 2,$1)_$(word 2,$2))_$(A_$(N_$(word 2,$1))_$(word 2,$3))) $(X_$(A_$(word 3,$1)_$(word 3,$2))_$(A_$(N_$(word 3,$1))_$(word 3,$3))) $(X_$(A_$(word 4,$1)_$(word 4,$2))_$(A_$(N_$(word 4,$1))_$(word 4,$3))) $(X_$(A_$(word 5,$1)_$(word 5,$2))_$(A_$(N_$(word 5,$1))_$(word 5,$3))) $(X_$(A_$(word 6,$1)_$(word 6,$2))_$(A_$(N_$(word 6,$1))_$(word 6,$3))) $(X_$(A_$(word 7,$1)_$(word 7,$2))_$(A_$(N_$(word 7,$1))_$(word 7,$3))) $(X_$(A_$(word 8,$1)_$(word 8,$2))_$(A_$(N_$(word 8,$1))_$(word 8,$3)))

MAJ32 = $(X_$(X_$(A_$(word 1,$1)_$(word 1,$2))_$(A_$(word 1,$1)_$(word 1,$3)))_$(A_$(word 1,$2)_$(word 1,$3))) $(X_$(X_$(A_$(word 2,$1)_$(word 2,$2))_$(A_$(word 2,$1)_$(word 2,$3)))_$(A_$(word 2,$2)_$(word 2,$3))) $(X_$(X_$(A_$(word 3,$1)_$(word 3,$2))_$(A_$(word 3,$1)_$(word 3,$3)))_$(A_$(word 3,$2)_$(word 3,$3))) $(X_$(X_$(A_$(word 4,$1)_$(word 4,$2))_$(A_$(word 4,$1)_$(word 4,$3)))_$(A_$(word 4,$2)_$(word 4,$3))) $(X_$(X_$(A_$(word 5,$1)_$(word 5,$2))_$(A_$(word 5,$1)_$(word 5,$3)))_$(A_$(word 5,$2)_$(word 5,$3))) $(X_$(X_$(A_$(word 6,$1)_$(word 6,$2))_$(A_$(word 6,$1)_$(word 6,$3)))_$(A_$(word 6,$2)_$(word 6,$3))) $(X_$(X_$(A_$(word 7,$1)_$(word 7,$2))_$(A_$(word 7,$1)_$(word 7,$3)))_$(A_$(word 7,$2)_$(word 7,$3))) $(X_$(X_$(A_$(word 8,$1)_$(word 8,$2))_$(A_$(word 8,$1)_$(word 8,$3)))_$(A_$(word 8,$2)_$(word 8,$3)))

# Rotations & shifts needed for SHA-256:
# ROTR2  (q=0, r=2): R2(w8,w1) R2(w1,w2) ... R2(w7,w8)
ROTR2  = $(R2_$(word 8,$1)_$(word 1,$1)) $(R2_$(word 1,$1)_$(word 2,$1)) $(R2_$(word 2,$1)_$(word 3,$1)) $(R2_$(word 3,$1)_$(word 4,$1)) $(R2_$(word 4,$1)_$(word 5,$1)) $(R2_$(word 5,$1)_$(word 6,$1)) $(R2_$(word 6,$1)_$(word 7,$1)) $(R2_$(word 7,$1)_$(word 8,$1))
# ROTR6  (q=1, r=2): shift right 1 nibble -> (w8 w1 w2 w3 w4 w5 w6 w7), then R2
ROTR6  = $(R2_$(word 7,$1)_$(word 8,$1)) $(R2_$(word 8,$1)_$(word 1,$1)) $(R2_$(word 1,$1)_$(word 2,$1)) $(R2_$(word 2,$1)_$(word 3,$1)) $(R2_$(word 3,$1)_$(word 4,$1)) $(R2_$(word 4,$1)_$(word 5,$1)) $(R2_$(word 5,$1)_$(word 6,$1)) $(R2_$(word 6,$1)_$(word 7,$1))
# ROTR7  (q=1, r=3)
ROTR7  = $(R3_$(word 7,$1)_$(word 8,$1)) $(R3_$(word 8,$1)_$(word 1,$1)) $(R3_$(word 1,$1)_$(word 2,$1)) $(R3_$(word 2,$1)_$(word 3,$1)) $(R3_$(word 3,$1)_$(word 4,$1)) $(R3_$(word 4,$1)_$(word 5,$1)) $(R3_$(word 5,$1)_$(word 6,$1)) $(R3_$(word 6,$1)_$(word 7,$1))
# ROTR11 (q=2, r=3)
ROTR11 = $(R3_$(word 6,$1)_$(word 7,$1)) $(R3_$(word 7,$1)_$(word 8,$1)) $(R3_$(word 8,$1)_$(word 1,$1)) $(R3_$(word 1,$1)_$(word 2,$1)) $(R3_$(word 2,$1)_$(word 3,$1)) $(R3_$(word 3,$1)_$(word 4,$1)) $(R3_$(word 4,$1)_$(word 5,$1)) $(R3_$(word 5,$1)_$(word 6,$1))
# ROTR13 (q=3, r=1)
ROTR13 = $(R1_$(word 5,$1)_$(word 6,$1)) $(R1_$(word 6,$1)_$(word 7,$1)) $(R1_$(word 7,$1)_$(word 8,$1)) $(R1_$(word 8,$1)_$(word 1,$1)) $(R1_$(word 1,$1)_$(word 2,$1)) $(R1_$(word 2,$1)_$(word 3,$1)) $(R1_$(word 3,$1)_$(word 4,$1)) $(R1_$(word 4,$1)_$(word 5,$1))
# ROTR17 (q=4, r=1)
ROTR17 = $(R1_$(word 4,$1)_$(word 5,$1)) $(R1_$(word 5,$1)_$(word 6,$1)) $(R1_$(word 6,$1)_$(word 7,$1)) $(R1_$(word 7,$1)_$(word 8,$1)) $(R1_$(word 8,$1)_$(word 1,$1)) $(R1_$(word 1,$1)_$(word 2,$1)) $(R1_$(word 2,$1)_$(word 3,$1)) $(R1_$(word 3,$1)_$(word 4,$1))
# ROTR18 (q=4, r=2)
ROTR18 = $(R2_$(word 4,$1)_$(word 5,$1)) $(R2_$(word 5,$1)_$(word 6,$1)) $(R2_$(word 6,$1)_$(word 7,$1)) $(R2_$(word 7,$1)_$(word 8,$1)) $(R2_$(word 8,$1)_$(word 1,$1)) $(R2_$(word 1,$1)_$(word 2,$1)) $(R2_$(word 2,$1)_$(word 3,$1)) $(R2_$(word 3,$1)_$(word 4,$1))
# ROTR19 (q=4, r=3)
ROTR19 = $(R3_$(word 4,$1)_$(word 5,$1)) $(R3_$(word 5,$1)_$(word 6,$1)) $(R3_$(word 6,$1)_$(word 7,$1)) $(R3_$(word 7,$1)_$(word 8,$1)) $(R3_$(word 8,$1)_$(word 1,$1)) $(R3_$(word 1,$1)_$(word 2,$1)) $(R3_$(word 2,$1)_$(word 3,$1)) $(R3_$(word 3,$1)_$(word 4,$1))
# ROTR22 (q=5, r=2)
ROTR22 = $(R2_$(word 3,$1)_$(word 4,$1)) $(R2_$(word 4,$1)_$(word 5,$1)) $(R2_$(word 5,$1)_$(word 6,$1)) $(R2_$(word 6,$1)_$(word 7,$1)) $(R2_$(word 7,$1)_$(word 8,$1)) $(R2_$(word 8,$1)_$(word 1,$1)) $(R2_$(word 1,$1)_$(word 2,$1)) $(R2_$(word 2,$1)_$(word 3,$1))
# ROTR25 (q=6, r=1)
ROTR25 = $(R1_$(word 2,$1)_$(word 3,$1)) $(R1_$(word 3,$1)_$(word 4,$1)) $(R1_$(word 4,$1)_$(word 5,$1)) $(R1_$(word 5,$1)_$(word 6,$1)) $(R1_$(word 6,$1)_$(word 7,$1)) $(R1_$(word 7,$1)_$(word 8,$1)) $(R1_$(word 8,$1)_$(word 1,$1)) $(R1_$(word 1,$1)_$(word 2,$1))
# SHR3  (q=0, r=3)
SHR3   = $(R3_0_$(word 1,$1)) $(R3_$(word 1,$1)_$(word 2,$1)) $(R3_$(word 2,$1)_$(word 3,$1)) $(R3_$(word 3,$1)_$(word 4,$1)) $(R3_$(word 4,$1)_$(word 5,$1)) $(R3_$(word 5,$1)_$(word 6,$1)) $(R3_$(word 6,$1)_$(word 7,$1)) $(R3_$(word 7,$1)_$(word 8,$1))
# SHR10 (q=2, r=2)
SHR10  = 0 0 $(R2_0_$(word 1,$1)) $(R2_$(word 1,$1)_$(word 2,$1)) $(R2_$(word 2,$1)_$(word 3,$1)) $(R2_$(word 3,$1)_$(word 4,$1)) $(R2_$(word 4,$1)_$(word 5,$1)) $(R2_$(word 5,$1)_$(word 6,$1))

SIG0 = $(call XOR32,$(call XOR32,$(call ROTR2,$1),$(call ROTR13,$1)),$(call ROTR22,$1))
SIG1 = $(call XOR32,$(call XOR32,$(call ROTR6,$1),$(call ROTR11,$1)),$(call ROTR25,$1))
sig0 = $(call XOR32,$(call XOR32,$(call ROTR7,$1),$(call ROTR18,$1)),$(call SHR3,$1))
sig1 = $(call XOR32,$(call XOR32,$(call ROTR17,$1),$(call ROTR19,$1)),$(call SHR10,$1))

# --- SHA-256 constants ---
H0_INIT := 6 a 0 9 e 6 6 7
H1_INIT := b b 6 7 a e 8 5
H2_INIT := 3 c 6 e f 3 7 2
H3_INIT := a 5 4 f f 5 3 a
H4_INIT := 5 1 0 e 5 2 7 f
H5_INIT := 9 b 0 5 6 8 8 c
H6_INIT := 1 f 8 3 d 9 a b
H7_INIT := 5 b e 0 c d 1 9

K_0  := 4 2 8 a 2 f 9 8
K_1  := 7 1 3 7 4 4 9 1
K_2  := b 5 c 0 f b c f
K_3  := e 9 b 5 d b a 5
K_4  := 3 9 5 6 c 2 5 b
K_5  := 5 9 f 1 1 1 f 1
K_6  := 9 2 3 f 8 2 a 4
K_7  := a b 1 c 5 e d 5
K_8  := d 8 0 7 a a 9 8
K_9  := 1 2 8 3 5 b 0 1
K_10 := 2 4 3 1 8 5 b e
K_11 := 5 5 0 c 7 d c 3
K_12 := 7 2 b e 5 d 7 4
K_13 := 8 0 d e b 1 f e
K_14 := 9 b d c 0 6 a 7
K_15 := c 1 9 b f 1 7 4
K_16 := e 4 9 b 6 9 c 1
K_17 := e f b e 4 7 8 6
K_18 := 0 f c 1 9 d c 6
K_19 := 2 4 0 c a 1 c c
K_20 := 2 d e 9 2 c 6 f
K_21 := 4 a 7 4 8 4 a a
K_22 := 5 c b 0 a 9 d c
K_23 := 7 6 f 9 8 8 d a
K_24 := 9 8 3 e 5 1 5 2
K_25 := a 8 3 1 c 6 6 d
K_26 := b 0 0 3 2 7 c 8
K_27 := b f 5 9 7 f c 7
K_28 := c 6 e 0 0 b f 3
K_29 := d 5 a 7 9 1 4 7
K_30 := 0 6 c a 6 3 5 1
K_31 := 1 4 2 9 2 9 6 7
K_32 := 2 7 b 7 0 a 8 5
K_33 := 2 e 1 b 2 1 3 8
K_34 := 4 d 2 c 6 d f c
K_35 := 5 3 3 8 0 d 1 3
K_36 := 6 5 0 a 7 3 5 4
K_37 := 7 6 6 a 0 a b b
K_38 := 8 1 c 2 c 9 2 e
K_39 := 9 2 7 2 2 c 8 5
K_40 := a 2 b f e 8 a 1
K_41 := a 8 1 a 6 6 4 b
K_42 := c 2 4 b 8 b 7 0
K_43 := c 7 6 c 5 1 a 3
K_44 := d 1 9 2 e 8 1 9
K_45 := d 6 9 9 0 6 2 4
K_46 := f 4 0 e 3 5 8 5
K_47 := 1 0 6 a a 0 7 0
K_48 := 1 9 a 4 c 1 1 6
K_49 := 1 e 3 7 6 c 0 8
K_50 := 2 7 4 8 7 7 4 c
K_51 := 3 4 b 0 b c b 5
K_52 := 3 9 1 c 0 c b 3
K_53 := 4 e d 8 a a 4 a
K_54 := 5 b 9 c c a 4 f
K_55 := 6 8 2 e 6 f f 3
K_56 := 7 4 8 f 8 2 e e
K_57 := 7 8 a 5 6 3 6 f
K_58 := 8 4 c 8 7 8 1 4
K_59 := 8 c c 7 0 2 0 8
K_60 := 9 0 b e f f f a
K_61 := a 4 5 0 6 c e b
K_62 := b e f 9 a 3 f 7
K_63 := c 6 7 1 7 8 f 2

# Precomputed index tables for message schedule (16..63) and rounds (0..63)
_M16_16:=0
_M15_16:=1
_M7_16:=9
_M2_16:=14
_WIDX := 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30 31 32 33 34 35 36 37 38 39 40 41 42 43 44 45 46 47 48 49 50 51 52 53 54 55 56 57 58 59 60 61 62 63
_RIDX := 0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 $(_WIDX)
_ALL64 := 0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30 31 32 33 34 35 36 37 38 39 40 41 42 43 44 45 46 47 48 49 50 51 52 53 54 55 56 57 58 59 60 61 62 63

# Build i-16, i-15, i-7, i-2 lookup tables via word indexing into _ALL64
_POS_LIST := 17 18 19 20 21 22 23 24 25 26 27 28 29 30 31 32 33 34 35 36 37 38 39 40 41 42 43 44 45 46 47 48 49 50 51 52 53 54 55 56 57 58 59 60 61 62 63 64
$(foreach p,$(_POS_LIST),\
  $(eval _i := $(word $(p),$(_ALL64)))\
  $(eval _p16 := $(word $(p),1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30 31 32 33 34 35 36 37 38 39 40 41 42 43 44 45 46 47 48))\
  $(eval _p15 := $(word $(p),1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30 31 32 33 34 35 36 37 38 39 40 41 42 43 44 45 46 47 48 49))\
  $(eval _p7  := $(word $(p),1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30 31 32 33 34 35 36 37 38 39 40 41 42 43 44 45 46 47 48 49 50 51 52 53 54 55 56 57))\
  $(eval _p2  := $(word $(p),1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30 31 32 33 34 35 36 37 38 39 40 41 42 43 44 45 46 47 48 49 50 51 52 53 54 55 56 57 58 59 60 61 62))\
  $(eval M16_$(_i) := $(word $(_p16),$(_ALL64)))\
  $(eval M15_$(_i) := $(word $(_p15),$(_ALL64)))\
  $(eval M7_$(_i)  := $(word $(_p7),$(_ALL64)))\
  $(eval M2_$(_i)  := $(word $(_p2),$(_ALL64)))\
)

# Compress one 512-bit block (128 space-separated nibbles in $1) updating H0..H7
define SHA256_COMPRESS
$(eval W_0  := $(wordlist 1,8,$1))\
$(eval W_1  := $(wordlist 9,16,$1))\
$(eval W_2  := $(wordlist 17,24,$1))\
$(eval W_3  := $(wordlist 25,32,$1))\
$(eval W_4  := $(wordlist 33,40,$1))\
$(eval W_5  := $(wordlist 41,48,$1))\
$(eval W_6  := $(wordlist 49,56,$1))\
$(eval W_7  := $(wordlist 57,64,$1))\
$(eval W_8  := $(wordlist 65,72,$1))\
$(eval W_9  := $(wordlist 73,80,$1))\
$(eval W_10 := $(wordlist 81,88,$1))\
$(eval W_11 := $(wordlist 89,96,$1))\
$(eval W_12 := $(wordlist 97,104,$1))\
$(eval W_13 := $(wordlist 105,112,$1))\
$(eval W_14 := $(wordlist 113,120,$1))\
$(eval W_15 := $(wordlist 121,128,$1))\
$(foreach i,$(_WIDX),$(eval W_$(i) := $(call ADD32,$(call ADD32,$(W_$(M16_$(i))),$(call sig0,$(W_$(M15_$(i))))),$(call ADD32,$(W_$(M7_$(i))),$(call sig1,$(W_$(M2_$(i))))))))\
$(eval _a := $(H0))\
$(eval _b := $(H1))\
$(eval _c := $(H2))\
$(eval _d := $(H3))\
$(eval _e := $(H4))\
$(eval _f := $(H5))\
$(eval _g := $(H6))\
$(eval _h := $(H7))\
$(foreach r,$(_RIDX),\
  $(eval _t1 := $(call ADD32,$(call ADD32,$(_h),$(call SIG1,$(_e))),$(call ADD32,$(call CH32,$(_e),$(_f),$(_g)),$(call ADD32,$(K_$(r)),$(W_$(r))))))\
  $(eval _t2 := $(call ADD32,$(call SIG0,$(_a)),$(call MAJ32,$(_a),$(_b),$(_c))))\
  $(eval _h := $(_g))\
  $(eval _g := $(_f))\
  $(eval _f := $(_e))\
  $(eval _e := $(call ADD32,$(_d),$(_t1)))\
  $(eval _d := $(_c))\
  $(eval _c := $(_b))\
  $(eval _b := $(_a))\
  $(eval _a := $(call ADD32,$(_t1),$(_t2)))\
)\
$(eval H0 := $(call ADD32,$(H0),$(_a)))\
$(eval H1 := $(call ADD32,$(H1),$(_b)))\
$(eval H2 := $(call ADD32,$(H2),$(_c)))\
$(eval H3 := $(call ADD32,$(H3),$(_d)))\
$(eval H4 := $(call ADD32,$(H4),$(_e)))\
$(eval H5 := $(call ADD32,$(H5),$(_f)))\
$(eval H6 := $(call ADD32,$(H6),$(_g)))\
$(eval H7 := $(call ADD32,$(H7),$(_h)))
endef

# Convert decimal count (0..65535) to 16-nibble (64-bit) big-endian bit length
# Using pure Make base-16 conversion via word counting!
_HEX16 := 0 1 2 3 4 5 6 7 8 9 a b c d e f
# Helper: multiply list of nibbles representing byte count by 8 -> bit length
# Easier: represent length as 8-nibble word and add 8 for each byte!
_EIGHT := 0 0 0 0 0 0 0 8
define LEN_BITS_WORD
$(eval _lb := 0 0 0 0 0 0 0 0)\
$(foreach _x,$1,$(eval _lb := $(call ADD32,$(_lb),$(_EIGHT))))\
$(_lb)
endef

# Pad a list of nibbles ($1, 2 nibbles per byte) and hash all 128-nibble blocks
define SHA256_BLOCKS_LOOP
$(if $1,$(call SHA256_COMPRESS,$(wordlist 1,128,$1))$(call SHA256_BLOCKS_LOOP,$(wordlist 129,999999,$1)))
endef

# Pad nibbles: append 8 0, then 0 0 until (len % 128) == 112, then 0*8 + bitlen(8 nibbles)
# Since we know byte count via wordlist, we can just build zero padding by chunking
_Z2   := 0 0
_Z4   := $(_Z2) $(_Z2)
_Z8   := $(_Z4) $(_Z4)
_Z16  := $(_Z8) $(_Z8)
_Z32  := $(_Z16) $(_Z16)
_Z64  := $(_Z32) $(_Z32)
_Z128 := $(_Z64) $(_Z64)

define PAD_TO_112
$(if $(word 129,$1),$(wordlist 1,128,$1) $(call PAD_TO_112,$(wordlist 129,999999,$1)),$(if $(word 113,$1),$(wordlist 1,128,$1 $(_Z128)) $(wordlist 1,112,$(_Z128)),$(wordlist 1,112,$1 $(_Z128))))
endef

# Count bytes = half the nibbles: pass every 2nd nibble via recursive pair stripping or just add 4 per nibble!
_FOUR := 0 0 0 0 0 0 0 4
define NIBBLES_TO_BITS
$(eval _nb := 0 0 0 0 0 0 0 0)\
$(foreach _x,$1,$(eval _nb := $(call ADD32,$(_nb),$(_FOUR))))\
$(_nb)
endef

define SHA256_NIBBLES
$(eval H0 := $(H0_INIT))\
$(eval H1 := $(H1_INIT))\
$(eval H2 := $(H2_INIT))\
$(eval H3 := $(H3_INIT))\
$(eval H4 := $(H4_INIT))\
$(eval H5 := $(H5_INIT))\
$(eval H6 := $(H6_INIT))\
$(eval H7 := $(H7_INIT))\
$(eval _bitlen := $(strip $(call NIBBLES_TO_BITS,$1)))\
$(eval _padded := $(strip $(call PAD_TO_112,$1 8 0)) 0 0 0 0 0 0 0 0 $(_bitlen))\
$(call SHA256_BLOCKS_LOOP,$(_padded))
endef

# Fast SHA256 for fixed-length interleaved buffers (we know exact bit length!)
define SHA256_FIXED
$(eval H0 := $(H0_INIT))\
$(eval H1 := $(H1_INIT))\
$(eval H2 := $(H2_INIT))\
$(eval H3 := $(H3_INIT))\
$(eval H4 := $(H4_INIT))\
$(eval H5 := $(H5_INIT))\
$(eval H6 := $(H6_INIT))\
$(eval H7 := $(H7_INIT))\
$(call SHA256_COMPRESS,$(wordlist 1,128,$1))\
$(call SHA256_COMPRESS,$(wordlist 129,256,$1))\
$(call SHA256_COMPRESS,$(wordlist 257,384,$1))
endef

# Reverse last 8 hex chars (which is H7 reversed!) and return 64 nibbles
REV_H7 = $(word 8,$(H7)) $(word 7,$(H7)) $(word 6,$(H7)) $(word 5,$(H7)) $(word 4,$(H7)) $(word 3,$(H7)) $(word 2,$(H7)) $(word 1,$(H7))
CUR_HEX64 = $(H0) $(H1) $(H2) $(H3) $(H4) $(H5) $(H6) $(call REV_H7)

# --- The 10 salts encoded as space-separated byte pairs (2 nibbles per byte, joined with :) ---
# Using "hi:lo" tokens so each salt byte is 1 Make word for instant interleaving!
S_0 := 6:a 6:f 7:2 6:4 6:1 6:e 6:c 6:5 6:e 6:3 6:8 6:9 7:4 7:a 5:f 6:1 6:2 7:3 7:5 7:2 6:4 5:f 7:3 6:1 6:c 7:4 5:f 7:0 6:1 7:2 7:4 3:1 5:f 7:3 7:4 7:5 7:0 6:9 6:4 5:f 7:3 7:4 7:5 7:0 6:9 6:4 5:f 7:3 7:4 7:5 7:0 6:9 6:4 5:f 3:1 5:f 4:c 4:c 4:f 4:3 5:f 4:9 4:e 4:3 5:2 4:5 4:1 5:3 4:5 5:f 4:1 4:1
S_1 := 6:a 6:f 7:2 6:4 6:1 6:e 6:c 6:5 6:e 6:3 6:8 6:9 7:4 7:a 5:f 6:1 6:2 7:3 7:5 7:2 6:4 5:f 7:3 6:1 6:c 7:4 5:f 7:0 6:1 7:2 7:4 3:2 5:f 7:6 6:5 7:2 7:9 5:f 7:3 6:9 6:c 6:c 7:9 5:f 6:e 6:f 6:e 7:3 6:5 6:e 7:3 6:5 5:f 3:2 5:f 4:c 4:c 4:f 4:3 5:f 4:5 4:e 4:8 4:1 4:e 4:3 4:5 5:f 4:2 4:2
S_2 := 6:a 6:f 7:2 6:4 6:1 6:e 6:c 6:5 6:e 6:3 6:8 6:9 7:4 7:a 5:f 6:1 6:2 7:3 7:5 7:2 6:4 5:f 7:3 6:1 6:c 7:4 5:f 7:0 6:1 7:2 7:4 3:3 5:f 7:5 7:4 7:4 6:5 7:2 6:c 7:9 5:f 7:0 6:f 6:9 6:e 7:4 6:c 6:5 7:3 7:3 5:f 3:3 5:f 4:c 4:c 4:f 4:3 5:f 4:d 4:1 5:8 4:9 4:d 5:5 4:d 5:f 4:3 4:3
S_3 := 6:a 6:f 7:2 6:4 6:1 6:e 6:c 6:5 6:e 6:3 6:8 6:9 7:4 7:a 5:f 6:1 6:2 7:3 7:5 7:2 6:4 5:f 7:3 6:1 6:c 7:4 5:f 7:0 6:1 7:2 7:4 3:4 5:f 6:6 6:9 6:e 6:1 6:c 5:f 7:3 6:9 6:c 6:c 7:9 5:f 6:2 6:9 7:4 7:3 5:f 3:4 5:f 4:c 4:c 4:f 4:3 5:f 4:f 5:6 4:5 5:2 5:f 3:1 3:0 3:0 3:0 5:f 4:4 4:4
S_4 := 6:a 6:f 7:2 6:4 6:1 6:e 6:c 6:5 6:e 6:3 6:8 6:9 7:4 7:a 5:f 6:1 6:2 7:3 7:5 7:2 6:4 5:f 7:3 6:1 6:c 7:4 5:f 7:0 6:1 7:2 7:4 3:5 5:f 6:d 6:f 7:2 6:5 5:f 7:2 6:1 6:e 6:4 6:f 6:d 5:f 6:2 7:9 7:4 6:5 7:3 5:f 3:5 5:f 4:c 4:c 4:f 4:3 5:f 4:1 4:2 5:5 4:e 4:4 4:1 4:e 4:3 4:5 5:f 4:5 4:5
S_5 := 6:a 6:f 7:2 6:4 6:1 6:e 6:c 6:5 6:e 6:3 6:8 6:9 7:4 7:a 5:f 6:1 6:2 7:3 7:5 7:2 6:4 5:f 7:3 6:1 6:c 7:4 5:f 7:0 6:1 7:2 7:4 3:6 5:f 6:5 7:8 7:4 7:2 6:1 5:f 6:c 6:f 6:e 6:7 5:f 7:3 6:1 6:c 7:4 5:f 3:6 5:f 4:c 4:c 4:f 4:3 5:f 4:7 4:5 4:e 4:5 5:2 4:1 5:4 4:5 5:f 4:6 4:6
S_6 := 6:a 6:f 7:2 6:4 6:1 6:e 6:c 6:5 6:e 6:3 6:8 6:9 7:4 7:a 5:f 6:1 6:2 7:3 7:5 7:2 6:4 5:f 7:3 6:1 6:c 7:4 5:f 7:0 6:1 7:2 7:4 3:7 5:f 6:1 6:e 6:f 7:4 6:8 6:5 7:2 5:f 7:3 6:1 6:c 7:4 5:f 6:2 6:c 6:f 6:3 6:b 5:f 3:7 5:f 4:c 4:c 4:f 4:3 5:f 4:6 4:9 4:c 4:c 5:f 4:7 4:7
S_7 := 6:a 6:f 7:2 6:4 6:1 6:e 6:c 6:5 6:e 6:3 6:8 6:9 7:4 7:a 5:f 6:1 6:2 7:3 7:5 7:2 6:4 5:f 7:3 6:1 6:c 7:4 5:f 7:0 6:1 7:2 7:4 3:8 5:f 6:a 7:5 7:3 7:4 5:f 6:6 6:f 7:2 5:f 6:c 6:9 6:e 6:5 7:3 5:f 3:8 5:f 4:c 4:c 4:f 4:3 5:f 4:d 4:1 4:e 5:9 5:f 4:d 4:1 4:e 5:9 5:f 4:8 4:8
S_8 := 6:a 6:f 7:2 6:4 6:1 6:e 6:c 6:5 6:e 6:3 6:8 6:9 7:4 7:a 5:f 6:1 6:2 7:3 7:5 7:2 6:4 5:f 7:3 6:1 6:c 7:4 5:f 7:0 6:1 7:2 7:4 3:9 5:f 7:9 6:5 7:4 5:f 6:1 6:e 6:f 7:4 6:8 6:5 7:2 5:f 7:3 6:1 6:c 7:4 5:f 3:9 5:f 4:c 4:c 4:f 4:3 5:f 4:d 4:f 5:2 4:5 5:f 4:9 4:9
S_9 := 6:a 6:f 7:2 6:4 6:1 6:e 6:c 6:5 6:e 6:3 6:8 6:9 7:4 7:a 5:f 6:1 6:2 7:3 7:5 7:2 6:4 5:f 7:3 6:1 6:c 7:4 5:f 7:0 6:1 7:2 7:4 3:1 3:0 5:f 6:6 6:9 6:e 6:1 6:c 5:f 6:c 6:f 6:e 6:7 5:f 7:3 6:1 6:c 7:4 5:f 3:1 3:0 5:f 4:c 4:c 4:f 4:3 5:f 4:5 4:e 4:4 5:f 4:f 4:6 5:f 5:3 4:1 4:c 5:4 5:3 5:f 4:a 4:a

# Bit lengths of (64 + len(S_k)) bytes in 8-nibble hex:
# S_0: 72 -> 136 bytes = 1088 bits = 0x440
# S_1: 70 -> 134 bytes = 1072 bits = 0x430
# S_2: 68 -> 132 bytes = 1056 bits = 0x420
# S_3: 69 -> 133 bytes = 1064 bits = 0x428
# S_4: 70 -> 134 bytes = 1072 bits = 0x430
# S_5: 67 -> 131 bytes = 1048 bits = 0x418
# S_6: 66 -> 130 bytes = 1040 bits = 0x410
# S_7: 67 -> 131 bytes = 1048 bits = 0x418
# S_8: 65 -> 129 bytes = 1032 bits = 0x408
# S_9: 73 -> 137 bytes = 1096 bits = 0x448
# (We'll compute exact padding dynamically via wordlist so it's 100% bug-proof!)
SBITS_0 := 0 0 0 0 0 4 4 0
SBITS_1 := 0 0 0 0 0 4 3 0
SBITS_2 := 0 0 0 0 0 4 2 0
SBITS_3 := 0 0 0 0 0 4 2 8
SBITS_4 := 0 0 0 0 0 4 3 0
SBITS_5 := 0 0 0 0 0 4 1 8
SBITS_6 := 0 0 0 0 0 4 1 0
SBITS_7 := 0 0 0 0 0 4 1 8
SBITS_8 := 0 0 0 0 0 4 0 0
SBITS_9 := 0 0 0 0 0 4 4 8

_1TO64 := 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30 31 32 33 34 35 36 37 38 39 40 41 42 43 44 45 46 47 48 49 50 51 52 53 54 55 56 57 58 59 60 61 62 63 64
_SPACE := $(subst x,,x x)

# Interleave 64 ASCII hex chars (from CUR_HEX64) with S_$1, pad to 384 nibbles (3 SHA-256 blocks), and hash!
define ROUND_STEP
$(eval _hx := $(CUR_HEX64))\
$(eval _inter := $(foreach i,$(_1TO64),$(ASC_$(word $(i),$(_hx))) $(subst :, ,$(word $(i),$(S_$1)))) $(subst :, ,$(wordlist 65,99,$(S_$1))))\
$(eval _blk3 := $(wordlist 1,368,$(_inter) 8 0 $(_Z128)) 0 0 0 0 0 0 0 0 $(SBITS_$1))\
$(call SHA256_FIXED,$(_blk3))
endef

# Split contiguous hex string (INPUT_HEX) into space-separated nibbles
SPLIT_HEX = $(strip $(subst 0,0 ,$(subst 1,1 ,$(subst 2,2 ,$(subst 3,3 ,$(subst 4,4 ,$(subst 5,5 ,$(subst 6,6 ,$(subst 7,7 ,$(subst 8,8 ,$(subst 9,9 ,$(subst a,a ,$(subst b,b ,$(subst c,c ,$(subst d,d ,$(subst e,e ,$(subst f,f ,$1)))))))))))))))))

# Normalize uppercase hex just in case
LOWER_HEX = $(subst A,a,$(subst B,b,$(subst C,c,$(subst D,d,$(subst E,e,$(subst F,f,$1))))))

# Execute SHA-257: initial SHA-256 + 35 rounds of (reverse last 8 + interleave salt + SHA-256)
_IN_NIBBLES := $(call SPLIT_HEX,$(call LOWER_HEX,$(INPUT_HEX)))
$(call SHA256_NIBBLES,$(_IN_NIBBLES))

_ROUNDS := 0 1 2 3 4 5 6 7 8 9 0 1 2 3 4 5 6 7 8 9 0 1 2 3 4 5 6 7 8 9 0 1 2 3 4
$(foreach s,$(_ROUNDS),$(call ROUND_STEP,$(s)))

RESULT := $(subst $(_SPACE),,$(CUR_HEX64))

all:
	@echo $(RESULT)
