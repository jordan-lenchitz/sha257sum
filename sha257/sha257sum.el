;;; sha257sum.el --- SHA-257 implementation in Emacs Lisp -*- lexical-binding: t; -*-

(defconst sha257--mask32 #xffffffff)

(defconst sha257--k
  [#x428a2f98 #x71374491 #xb5c0fbcf #xe9b5dba5
   #x3956c25b #x59f111f1 #x923f82a4 #xab1c5ed5
   #xd807aa98 #x12835b01 #x243185be #x550c7dc3
   #x72be5d74 #x80deb1fe #x9bdc06a7 #xc19bf174
   #xe49b69c1 #xefbe4786 #x0fc19dc6 #x240ca1cc
   #x2de92c6f #x4a7484aa #x5cb0a9dc #x76f988da
   #x983e5152 #xa831c66d #xb00327c8 #xbf597fc7
   #xc6e00bf3 #xd5a79147 #x06ca6351 #x14292967
   #x27b70a85 #x2e1b2138 #x4d2c6dfc #x53380d13
   #x650a7354 #x766a0abb #x81c2c92e #x92722c85
   #xa2bfe8a1 #xa81a664b #xc24b8b70 #xc76c51a3
   #xd192e819 #xd6990624 #xf40e3585 #x106aa070
   #x19a4c116 #x1e376c08 #x2748774c #x34b0bcb5
   #x391c0cb3 #x4ed8aa4a #x5b9cca4f #x682e6ff3
   #x748f82ee #x78a5636f #x84c87814 #x8cc70208
   #x90befffa #xa4506ceb #xbef9a3f7 #xc67178f2])

(defconst sha257--salts
  ["jordanlenchitz_absurd_salt_part1_stupid_stupid_stupid_1_LLOC_INCREASE_AA"
   "jordanlenchitz_absurd_salt_part2_very_silly_nonsense_2_LLOC_ENHANCE_BB"
   "jordanlenchitz_absurd_salt_part3_utterly_pointless_3_LLOC_MAXIMUM_CC"
   "jordanlenchitz_absurd_salt_part4_final_silly_bits_4_LLOC_OVER_1000_DD"
   "jordanlenchitz_absurd_salt_part5_more_random_bytes_5_LLOC_ABUNDANCE_EE"
   "jordanlenchitz_absurd_salt_part6_extra_long_salt_6_LLOC_GENERATE_FF"
   "jordanlenchitz_absurd_salt_part7_another_salt_block_7_LLOC_FILL_GG"
   "jordanlenchitz_absurd_salt_part8_just_for_lines_8_LLOC_MANY_MANY_HH"
   "jordanlenchitz_absurd_salt_part9_yet_another_salt_9_LLOC_MORE_II"
   "jordanlenchitz_absurd_salt_part10_final_long_salt_10_LLOC_END_OF_SALTS_JJ"])

(defsubst sha257--u32 (x)
  (logand x sha257--mask32))

(defsubst sha257--rotr (x n)
  (logand (logior (ash x (- n)) (ash x (- 32 n))) sha257--mask32))

(defun sha257--sha256 (bytes)
  (let* ((h (vector #x6a09e667 #xbb67ae85 #x3c6ef372 #xa54ff53a
                    #x510e527f #x9b05688c #x1f83d9ab #x5be0cd19))
         (len (length bytes))
         (rem (% (+ len 9) 64))
         (pad-len (if (= rem 0) (+ len 9) (+ len 9 (- 64 rem))))
         (padded (make-vector pad-len 0))
         (bits (* len 8))
         (w (make-vector 64 0)))
    (dotimes (i len)
      (aset padded i (aref bytes i)))
    (aset padded len #x80)
    (dotimes (i 8)
      (aset padded (+ (- pad-len 8) i)
            (logand (ash bits (* (- 7 i) -8)) #xff)))
    (let ((off 0))
      (while (< off pad-len)
        (dotimes (i 16)
          (let ((b (+ off (* i 4))))
            (aset w i (logior (ash (aref padded b) 24)
                              (ash (aref padded (+ b 1)) 16)
                              (ash (aref padded (+ b 2)) 8)
                              (aref padded (+ b 3))))))
        (let ((i 16))
          (while (< i 64)
            (let* ((w15 (aref w (- i 15)))
                   (w2 (aref w (- i 2)))
                   (s0 (logxor (sha257--rotr w15 7)
                               (sha257--rotr w15 18)
                               (ash w15 -3)))
                   (s1 (logxor (sha257--rotr w2 17)
                               (sha257--rotr w2 19)
                               (ash w2 -10))))
              (aset w i (sha257--u32 (+ (aref w (- i 16)) s0
                                        (aref w (- i 7)) s1))))
            (setq i (1+ i))))
        (let ((a (aref h 0)) (b (aref h 1)) (c (aref h 2)) (d (aref h 3))
              (e (aref h 4)) (f (aref h 5)) (g (aref h 6)) (hh (aref h 7)))
          (dotimes (i 64)
            (let* ((S1 (logxor (sha257--rotr e 6)
                               (sha257--rotr e 11)
                               (sha257--rotr e 25)))
                   (ch (logxor (logand e f)
                               (logand (logand (lognot e) sha257--mask32) g)))
                   (t1 (sha257--u32 (+ hh S1 ch (aref sha257--k i) (aref w i))))
                   (S0 (logxor (sha257--rotr a 2)
                               (sha257--rotr a 13)
                               (sha257--rotr a 22)))
                   (maj (logxor (logand a b) (logand a c) (logand b c)))
                   (t2 (sha257--u32 (+ S0 maj))))
              (setq hh g g f f e e (sha257--u32 (+ d t1))
                    d c c b b a a (sha257--u32 (+ t1 t2)))))
          (aset h 0 (sha257--u32 (+ (aref h 0) a)))
          (aset h 1 (sha257--u32 (+ (aref h 1) b)))
          (aset h 2 (sha257--u32 (+ (aref h 2) c)))
          (aset h 3 (sha257--u32 (+ (aref h 3) d)))
          (aset h 4 (sha257--u32 (+ (aref h 4) e)))
          (aset h 5 (sha257--u32 (+ (aref h 5) f)))
          (aset h 6 (sha257--u32 (+ (aref h 6) g)))
          (aset h 7 (sha257--u32 (+ (aref h 7) hh))))
        (setq off (+ off 64))))
    (mapconcat (lambda (v) (format "%08x" v)) h "")))

(defun sha257--reverse-suffix (s)
  (let* ((n (length s))
         (prefix (substring s 0 (- n 8)))
         (suffix (substring s (- n 8) n))
         (rev (make-string 8 0)))
    (dotimes (i 8)
      (aset rev i (aref suffix (- 7 i))))
    (concat prefix rev)))

(defun sha257--interleave (a b)
  (let* ((la (length a))
         (lb (length b))
         (m (max la lb))
         (out (make-vector (+ la lb) 0))
         (j 0))
    (dotimes (k m)
      (when (< k la)
        (aset out j (aref a k))
        (setq j (1+ j)))
      (when (< k lb)
        (aset out j (aref b k))
        (setq j (1+ j))))
    out))

(defun sha257--calculate (bytes)
  (let ((cur bytes))
    (dotimes (r 35)
      (let* ((h (sha257--sha256 cur))
             (rev (sha257--reverse-suffix h)))
        (setq cur (sha257--interleave rev (aref sha257--salts (% r 10))))))
    (sha257--reverse-suffix (sha257--sha256 cur))))

(defun sha257--read-file-bytes (path)
  (with-temp-buffer
    (set-buffer-multibyte nil)
    (insert-file-contents-literally path)
    (buffer-string)))

(defun sha257--main ()
  (let ((args command-line-args-left))
    (setq command-line-args-left nil)
    (when (and args (string= (car args) "--"))
      (setq args (cdr args)))
    (when (< (length args) 1)
      (princ "Usage: emacs --batch --script sha257sum.el -- <string> | -f <file>\n"
             #'external-debugging-output)
      (kill-emacs 1))
    (let ((bytes
           (if (string= (car args) "-f")
               (progn
                 (when (< (length args) 2)
                   (princ "Usage: emacs --batch --script sha257sum.el -- -f <file>\n"
                          #'external-debugging-output)
                   (kill-emacs 1))
                 (sha257--read-file-bytes (cadr args)))
             (encode-coding-string (car args) 'utf-8 t))))
      (princ (format "%s\n" (sha257--calculate bytes))))))

(sha257--main)
