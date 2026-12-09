#lang racket/base

(require racket/file
         racket/format
         racket/string
         racket/vector)

(define MASK32 #xFFFFFFFF)

(define (u32 x) (bitwise-and x MASK32))

(define (rotr x n)
  (u32 (bitwise-ior (arithmetic-shift x (- n))
                    (arithmetic-shift x (- 32 n)))))

(define H-INIT
  (vector #x6a09e667 #xbb67ae85 #x3c6ef372 #xa54ff53a
          #x510e527f #x9b05688c #x1f83d9ab #x5be0cd19))

(define K-CONST
  (vector
   #x428a2f98 #x71374491 #xb5c0fbcf #xe9b5dba5 #x3956c25b #x59f111f1 #x923f82a4 #xab1c5ed5
   #xd807aa98 #x12835b01 #x243185be #x550c7dc3 #x72be5d74 #x80deb1fe #x9bdc06a7 #xc19bf174
   #xe49b69c1 #xefbe4786 #x0fc19dc6 #x240ca1cc #x2de92c6f #x4a7484aa #x5cb0a9dc #x76f988da
   #x983e5152 #xa831c66d #xb00327c8 #xbf597fc7 #xc6e00bf3 #xd5a79147 #x06ca6351 #x14292967
   #x27b70a85 #x2e1b2138 #x4d2c6dfc #x53380d13 #x650a7354 #x766a0abb #x81c2c92e #x92722c85
   #xa2bfe8a1 #xa81a664b #xc24b8b70 #xc76c51a3 #xd192e819 #xd6990624 #xf40e3585 #x106aa070
   #x19a4c116 #x1e376c08 #x2748774c #x34b0bcb5 #x391c0cb3 #x4ed8aa4a #x5b9cca4f #x682e6ff3
   #x748f82ee #x78a5636f #x84c87814 #x8cc70208 #x90befffa #xa4506ceb #xbef9a3f7 #xc67178f2))

(define SALTS
  (vector
   #"jordanlenchitz_absurd_salt_part1_stupid_stupid_stupid_1_LLOC_INCREASE_AA"
   #"jordanlenchitz_absurd_salt_part2_very_silly_nonsense_2_LLOC_ENHANCE_BB"
   #"jordanlenchitz_absurd_salt_part3_utterly_pointless_3_LLOC_MAXIMUM_CC"
   #"jordanlenchitz_absurd_salt_part4_final_silly_bits_4_LLOC_OVER_1000_DD"
   #"jordanlenchitz_absurd_salt_part5_more_random_bytes_5_LLOC_ABUNDANCE_EE"
   #"jordanlenchitz_absurd_salt_part6_extra_long_salt_6_LLOC_GENERATE_FF"
   #"jordanlenchitz_absurd_salt_part7_another_salt_block_7_LLOC_FILL_GG"
   #"jordanlenchitz_absurd_salt_part8_just_for_lines_8_LLOC_MANY_MANY_HH"
   #"jordanlenchitz_absurd_salt_part9_yet_another_salt_9_LLOC_MORE_II"
   #"jordanlenchitz_absurd_salt_part10_final_long_salt_10_LLOC_END_OF_SALTS_JJ"))

(define (sha256-hex data)
  (define h (vector-copy H-INIT))
  (define len (bytes-length data))
  (define bit-len (* len 8))
  (define pad-zeros (modulo (- 55 (modulo len 64)) 64))
  (define total (+ len 1 pad-zeros 8))
  (define msg (make-bytes total 0))
  (bytes-copy! msg 0 data)
  (bytes-set! msg len #x80)
  (for ([i (in-range 8)])
    (bytes-set! msg (+ (- total 8) i)
                (bitwise-and (arithmetic-shift bit-len (- (* (- 7 i) 8))) #xff)))

  (define w (make-vector 64 0))
  (for ([offset (in-range 0 total 64)])
    (for ([i (in-range 16)])
      (define base (+ offset (* i 4)))
      (vector-set! w i
                   (bitwise-ior
                    (arithmetic-shift (bytes-ref msg base) 24)
                    (arithmetic-shift (bytes-ref msg (+ base 1)) 16)
                    (arithmetic-shift (bytes-ref msg (+ base 2)) 8)
                    (bytes-ref msg (+ base 3)))))
    (for ([i (in-range 16 64)])
      (define w15 (vector-ref w (- i 15)))
      (define w2 (vector-ref w (- i 2)))
      (define s0 (bitwise-xor (rotr w15 7) (rotr w15 18) (arithmetic-shift w15 -3)))
      (define s1 (bitwise-xor (rotr w2 17) (rotr w2 19) (arithmetic-shift w2 -10)))
      (vector-set! w i (u32 (+ (vector-ref w (- i 16)) s0 (vector-ref w (- i 7)) s1))))

    (define a (vector-ref h 0))
    (define b (vector-ref h 1))
    (define c (vector-ref h 2))
    (define d (vector-ref h 3))
    (define e (vector-ref h 4))
    (define f (vector-ref h 5))
    (define g (vector-ref h 6))
    (define hh (vector-ref h 7))

    (for ([i (in-range 64)])
      (define s1 (bitwise-xor (rotr e 6) (rotr e 11) (rotr e 25)))
      (define ch (bitwise-xor (bitwise-and e f) (bitwise-and (u32 (bitwise-not e)) g)))
      (define t1 (u32 (+ hh s1 ch (vector-ref K-CONST i) (vector-ref w i))))
      (define s0 (bitwise-xor (rotr a 2) (rotr a 13) (rotr a 22)))
      (define maj (bitwise-xor (bitwise-and a b) (bitwise-and a c) (bitwise-and b c)))
      (define t2 (u32 (+ s0 maj)))

      (set! hh g)
      (set! g f)
      (set! f e)
      (set! e (u32 (+ d t1)))
      (set! d c)
      (set! c b)
      (set! b a)
      (set! a (u32 (+ t1 t2))))

    (vector-set! h 0 (u32 (+ (vector-ref h 0) a)))
    (vector-set! h 1 (u32 (+ (vector-ref h 1) b)))
    (vector-set! h 2 (u32 (+ (vector-ref h 2) c)))
    (vector-set! h 3 (u32 (+ (vector-ref h 3) d)))
    (vector-set! h 4 (u32 (+ (vector-ref h 4) e)))
    (vector-set! h 5 (u32 (+ (vector-ref h 5) f)))
    (vector-set! h 6 (u32 (+ (vector-ref h 6) g)))
    (vector-set! h 7 (u32 (+ (vector-ref h 7) hh))))

  (apply string-append
         (for/list ([word (in-vector h)])
           (~r word #:base 16 #:min-width 8 #:pad-string "0"))))

(define (reverse-last8 hex)
  (string-append
   (substring hex 0 56)
   (list->string (reverse (string->list (substring hex 56 64))))))

(define (interleave a b)
  (define la (bytes-length a))
  (define lb (bytes-length b))
  (define max-len (max la lb))
  (define out (make-bytes (+ la lb) 0))
  (define pos 0)
  (for ([i (in-range max-len)])
    (when (< i la)
      (bytes-set! out pos (bytes-ref a i))
      (set! pos (+ pos 1)))
    (when (< i lb)
      (bytes-set! out pos (bytes-ref b i))
      (set! pos (+ pos 1))))
  out)

(define (sha257sum data)
  (define buf data)
  (for ([i (in-range 35)])
    (define mod (reverse-last8 (sha256-hex buf)))
    (set! buf (interleave (string->bytes/utf-8 mod) (vector-ref SALTS (modulo i 10)))))
  (reverse-last8 (sha256-hex buf)))

(define args (current-command-line-arguments))
(when (> (vector-length args) 0)
  (define data
    (if (and (string=? (vector-ref args 0) "-f") (>= (vector-length args) 2))
        (file->bytes (vector-ref args 1))
        (string->bytes/utf-8 (vector-ref args 0))))
  (displayln (sha257sum data)))
