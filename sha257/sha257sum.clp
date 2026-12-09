; Pure CLIPS (NASA Expert System) implementation of sha257sum
; Uses Rete forward-chaining production rules to drive the 35 salt-interleaved rounds.

(defglobal
  ?*P2* = (create$
    1 2 4 8 16 32 64 128 256 512 1024 2048 4096 8192 16384 32768
    65536 131072 262144 524288 1048576 2097152 4194304 8388608
    16777216 33554432 67108864 134217728 268435456 536870912
    1073741824 2147483648 4294967296)
  ?*XOR4* = (create$
     0  1  2  3  4  5  6  7  8  9 10 11 12 13 14 15
     1  0  3  2  5  4  7  6  9  8 11 10 13 12 15 14
     2  3  0  1  6  7  4  5 10 11  8  9 14 15 12 13
     3  2  1  0  7  6  5  4 11 10  9  8 15 14 13 12
     4  5  6  7  0  1  2  3 12 13 14 15  8  9 10 11
     5  4  7  6  1  0  3  2 13 12 15 14  9  8 11 10
     6  7  4  5  2  3  0  1 14 15 12 13 10 11  8  9
     7  6  5  4  3  2  1  0 15 14 13 12 11 10  9  8
     8  9 10 11 12 13 14 15  0  1  2  3  4  5  6  7
     9  8 11 10 13 12 15 14  1  0  3  2  5  4  7  6
    10 11  8  9 14 15 12 13  2  3  0  1  6  7  4  5
    11 10  9  8 15 14 13 12  3  2  1  0  7  6  5  4
    12 13 14 15  8  9 10 11  4  5  6  7  0  1  2  3
    13 12 15 14  9  8 11 10  5  4  7  6  1  0  3  2
    14 15 12 13 10 11  8  9  6  7  4  5  2  3  0  1
    15 14 13 12 11 10  9  8  7  6  5  4  3  2  1  0)
  ?*AND4* = (create$
    0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
    0 1 0 1 0 1 0 1 0 1 0 1 0 1 0 1
    0 0 2 2 0 0 2 2 0 0 2 2 0 0 2 2
    0 1 2 3 0 1 2 3 0 1 2 3 0 1 2 3
    0 0 0 0 4 4 4 4 0 0 0 0 4 4 4 4
    0 1 0 1 4 5 4 5 0 1 0 1 4 5 4 5
    0 0 2 2 4 4 6 6 0 0 2 2 4 4 6 6
    0 1 2 3 4 5 6 7 0 1 2 3 4 5 6 7
    0 0 0 0 0 0 0 0 8 8 8 8 8 8 8 8
    0 1 0 1 0 1 0 1 8 9 8 9 8 9 8 9
    0 0 2 2 0 0 2 2 8 8 10 10 8 8 10 10
    0 1 2 3 0 1 2 3 8 9 10 11 8 9 10 11
    0 0 0 0 4 4 4 4 8 8 8 8 12 12 12 12
    0 1 0 1 4 5 4 5 8 9 8 9 12 13 12 13
    0 0 2 2 4 4 6 6 8 8 10 10 12 12 14 14
    0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15)
  ?*K* = (create$
    1116352408 1899447441 3049323471 3921009573  961987163 1508970993 2453635748 2870763221
    3624381080  310598401  607225278 1426881987 1925078388 2162078206 2614888103 3248222580
    3835390401 4022224774  264347078  604807628  770255983 1249150122 1555081692 1996064986
    2554220882 2821834349 2952996808 3210313671 3336571891 3584528711  113926993  338241895
     666307205  773529912 1294757372 1396182291 1695183700 1986661051 2177026350 2456956037
    2730485921 2820302411 3259730800 3345764771 3516065817 3600352804 4094571909  275423344
     430227734  506948616  659060556  883997877  958139571 1322822218 1537002063 1747873779
    1955562222 2024104815 2227730452 2361852424 2428436474 2756734187 3204031479 3329325298)
  ?*HEX* = "0123456789abcdef"
  ?*SALTS* = (create$
    "jordanlenchitz_absurd_salt_part1_stupid_stupid_stupid_1_LLOC_INCREASE_AA"
    "jordanlenchitz_absurd_salt_part2_very_silly_nonsense_2_LLOC_ENHANCE_BB"
    "jordanlenchitz_absurd_salt_part3_utterly_pointless_3_LLOC_MAXIMUM_CC"
    "jordanlenchitz_absurd_salt_part4_final_silly_bits_4_LLOC_OVER_1000_DD"
    "jordanlenchitz_absurd_salt_part5_more_random_bytes_5_LLOC_ABUNDANCE_EE"
    "jordanlenchitz_absurd_salt_part6_extra_long_salt_6_LLOC_GENERATE_FF"
    "jordanlenchitz_absurd_salt_part7_another_salt_block_7_LLOC_FILL_GG"
    "jordanlenchitz_absurd_salt_part8_just_for_lines_8_LLOC_MANY_MANY_HH"
    "jordanlenchitz_absurd_salt_part9_yet_another_salt_9_LLOC_MORE_II"
    "jordanlenchitz_absurd_salt_part10_final_long_salt_10_LLOC_END_OF_SALTS_JJ")
  ?*ASCII* = " !\"#$%&'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~"
)

(deffunction u32-mod (?x)
  (mod ?x 4294967296))

(deffunction u32-shr (?x ?n)
  (div ?x (nth$ (+ ?n 1) ?*P2*)))

(deffunction u32-rotr (?x ?n)
  (bind ?p (nth$ (+ ?n 1) ?*P2*))
  (bind ?q (nth$ (- 33 ?n) ?*P2*))
  (+ (div ?x ?p) (* (mod ?x ?p) ?q)))

(deffunction u32-xor (?a ?b)
  (bind ?r 0)
  (bind ?m 1)
  (loop-for-count 8
    (bind ?na (mod ?a 16))
    (bind ?nb (mod ?b 16))
    (bind ?r (+ ?r (* (nth$ (+ (* ?na 16) ?nb 1) ?*XOR4*) ?m)))
    (bind ?a (div ?a 16))
    (bind ?b (div ?b 16))
    (bind ?m (* ?m 16)))
  ?r)

(deffunction u32-and (?a ?b)
  (bind ?r 0)
  (bind ?m 1)
  (loop-for-count 8
    (bind ?na (mod ?a 16))
    (bind ?nb (mod ?b 16))
    (bind ?r (+ ?r (* (nth$ (+ (* ?na 16) ?nb 1) ?*AND4*) ?m)))
    (bind ?a (div ?a 16))
    (bind ?b (div ?b 16))
    (bind ?m (* ?m 16)))
  ?r)

(deffunction u32-hex (?x)
  (bind ?s "")
  (bind ?i 7)
  (while (>= ?i 0)
    (bind ?nib (mod (div ?x (nth$ (+ (* ?i 4) 1) ?*P2*)) 16))
    (bind ?s (str-cat ?s (sub-string (+ ?nib 1) (+ ?nib 1) ?*HEX*)))
    (bind ?i (- ?i 1)))
  ?s)

(deffunction hex-digit (?c)
  (- (str-index ?c ?*HEX*) 1))

(deffunction hex-to-bytes (?h)
  (bind ?n (div (str-length ?h) 2))
  (bind ?res (create$))
  (loop-for-count (?i 1 ?n)
    (bind ?hi (hex-digit (sub-string (- (* ?i 2) 1) (- (* ?i 2) 1) ?h)))
    (bind ?lo (hex-digit (sub-string (* ?i 2) (* ?i 2) ?h)))
    (bind ?res (create$ ?res (+ (* ?hi 16) ?lo))))
  ?res)

(deffunction ascii-to-bytes (?s)
  (bind ?n (str-length ?s))
  (bind ?res (create$))
  (loop-for-count (?i 1 ?n)
    (bind ?ch (sub-string ?i ?i ?s))
    (bind ?idx (str-index ?ch ?*ASCII*))
    (bind ?res (create$ ?res (+ ?idx 31))))
  ?res)

(deffunction sha256-bytes (?bytes)
  (bind ?len (length$ ?bytes))
  (bind ?pad (create$ ?bytes 128))
  (while (<> (mod (length$ ?pad) 64) 56)
    (bind ?pad (create$ ?pad 0)))
  (bind ?bits (* ?len 8))
  (bind ?pad (create$ ?pad
    0 0 0 0
    (mod (div ?bits 16777216) 256)
    (mod (div ?bits 65536) 256)
    (mod (div ?bits 256) 256)
    (mod ?bits 256)))

  (bind ?h0 1779033703)
  (bind ?h1 3144134277)
  (bind ?h2 1013904242)
  (bind ?h3 2773480762)
  (bind ?h4 1359893119)
  (bind ?h5 2600822924)
  (bind ?h6 528734635)
  (bind ?h7 1541459225)

  (bind ?nblocks (div (length$ ?pad) 64))
  (loop-for-count (?blk 0 (- ?nblocks 1))
    (bind ?off (* ?blk 64))
    (bind ?w (create$))
    (loop-for-count (?i 0 15)
      (bind ?b0 (nth$ (+ ?off (* ?i 4) 1) ?pad))
      (bind ?b1 (nth$ (+ ?off (* ?i 4) 2) ?pad))
      (bind ?b2 (nth$ (+ ?off (* ?i 4) 3) ?pad))
      (bind ?b3 (nth$ (+ ?off (* ?i 4) 4) ?pad))
      (bind ?w (create$ ?w (+ (* ?b0 16777216) (* ?b1 65536) (* ?b2 256) ?b3))))
    (loop-for-count (?i 16 63)
      (bind ?w15 (nth$ (- ?i 14) ?w))
      (bind ?s0 (u32-xor (u32-xor (u32-rotr ?w15 7) (u32-rotr ?w15 18)) (u32-shr ?w15 3)))
      (bind ?w2 (nth$ (- ?i 1) ?w))
      (bind ?s1 (u32-xor (u32-xor (u32-rotr ?w2 17) (u32-rotr ?w2 19)) (u32-shr ?w2 10)))
      (bind ?wi (u32-mod (+ (nth$ (- ?i 15) ?w) ?s0 (nth$ (- ?i 6) ?w) ?s1)))
      (bind ?w (create$ ?w ?wi)))

    (bind ?a ?h0) (bind ?b ?h1) (bind ?c ?h2) (bind ?d ?h3)
    (bind ?e ?h4) (bind ?f ?h5) (bind ?g ?h6) (bind ?h ?h7)

    (loop-for-count (?i 1 64)
      (bind ?S1 (u32-xor (u32-xor (u32-rotr ?e 6) (u32-rotr ?e 11)) (u32-rotr ?e 25)))
      (bind ?ch (u32-xor (u32-and ?e ?f) (u32-and (- 4294967295 ?e) ?g)))
      (bind ?t1 (u32-mod (+ ?h ?S1 ?ch (nth$ ?i ?*K*) (nth$ ?i ?w))))
      (bind ?S0 (u32-xor (u32-xor (u32-rotr ?a 2) (u32-rotr ?a 13)) (u32-rotr ?a 22)))
      (bind ?maj (u32-xor (u32-xor (u32-and ?a ?b) (u32-and ?a ?c)) (u32-and ?b ?c)))
      (bind ?t2 (u32-mod (+ ?S0 ?maj)))
      (bind ?h ?g) (bind ?g ?f) (bind ?f ?e)
      (bind ?e (u32-mod (+ ?d ?t1)))
      (bind ?d ?c) (bind ?c ?b) (bind ?b ?a)
      (bind ?a (u32-mod (+ ?t1 ?t2))))

    (bind ?h0 (u32-mod (+ ?h0 ?a)))
    (bind ?h1 (u32-mod (+ ?h1 ?b)))
    (bind ?h2 (u32-mod (+ ?h2 ?c)))
    (bind ?h3 (u32-mod (+ ?h3 ?d)))
    (bind ?h4 (u32-mod (+ ?h4 ?e)))
    (bind ?h5 (u32-mod (+ ?h5 ?f)))
    (bind ?h6 (u32-mod (+ ?h6 ?g)))
    (bind ?h7 (u32-mod (+ ?h7 ?h))))

  (str-cat (u32-hex ?h0) (u32-hex ?h1) (u32-hex ?h2) (u32-hex ?h3)
           (u32-hex ?h4) (u32-hex ?h5) (u32-hex ?h6) (u32-hex ?h7)))

(deffunction rev-last8 (?s)
  (str-cat
    (sub-string 1 56 ?s)
    (sub-string 64 64 ?s) (sub-string 63 63 ?s) (sub-string 62 62 ?s) (sub-string 61 61 ?s)
    (sub-string 60 60 ?s) (sub-string 59 59 ?s) (sub-string 58 58 ?s) (sub-string 57 57 ?s)))

(deffunction interleave (?hex-str ?salt-str)
  (bind ?hb (ascii-to-bytes ?hex-str))
  (bind ?sb (ascii-to-bytes ?salt-str))
  (bind ?hlen (length$ ?hb))
  (bind ?slen (length$ ?sb))
  (bind ?mlen (max ?hlen ?slen))
  (bind ?out (create$))
  (loop-for-count (?k 1 ?mlen)
    (if (<= ?k ?hlen) then (bind ?out (create$ ?out (nth$ ?k ?hb))))
    (if (<= ?k ?slen) then (bind ?out (create$ ?out (nth$ ?k ?sb)))))
  ?out)

(deftemplate sha-state
  (slot round (type INTEGER))
  (multislot bytes))

(defrule start-from-hex
  ?f <- (input-hex ?h)
  =>
  (retract ?f)
  (assert (sha-state (round 0) (bytes (hex-to-bytes ?h)))))

(defrule processing-block
  ?f <- (sha-state (round ?r&:(< ?r 35)) (bytes $?b))
  =>
  (retract ?f)
  (bind ?dig (rev-last8 (sha256-bytes ?b)))
  (bind ?salt (nth$ (+ (mod ?r 10) 1) ?*SALTS*))
  (assert (sha-state (round (+ ?r 1)) (bytes (interleave ?dig ?salt)))))

(defrule finalize-digest
  ?f <- (sha-state (round 35) (bytes $?b))
  =>
  (retract ?f)
  (printout t (rev-last8 (sha256-bytes ?b)) crlf))
