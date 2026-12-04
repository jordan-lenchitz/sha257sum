(import '[java.io File FileInputStream])

(def ^:private mask32 0xffffffff)

(defn- prime? [n]
  (cond
    (< n 2) false
    (= n 2) true
    (zero? (mod n 2)) false
    :else (let [lim (long (Math/sqrt n))]
            (loop [d 3]
              (cond
                (> d lim) true
                (zero? (mod n d)) false
                :else (recur (+ d 2)))))))

(defn- first-primes [cnt]
  (take cnt (filter prime? (iterate inc 2))))

(defn- frac-u32 [v]
  (bit-and (long (* (- v (Math/floor v)) 4294967296.0)) mask32))

(def ^:private init-h
  (long-array (map #(frac-u32 (Math/sqrt %)) (first-primes 8))))

(def ^:private round-k
  (long-array (map #(frac-u32 (Math/cbrt %)) (first-primes 64))))

(defn- rotr ^long [^long x ^long n]
  (bit-and (bit-or (unsigned-bit-shift-right x n)
                   (bit-shift-left x (- 32 n)))
           mask32))

(defn sha256 [^bytes data]
  (let [len (alength data)
        bit-len (* (long len) 8)
        pad-zeros (mod (- 55 (mod len 64)) 64)
        total (+ len 1 pad-zeros 8)
        padded (byte-array total)]
    (System/arraycopy data 0 padded 0 len)
    (aset padded len (unchecked-byte 0x80))
    (dotimes [i 8]
      (aset padded (+ len 1 pad-zeros i)
            (unchecked-byte (bit-and (unsigned-bit-shift-right bit-len (* (- 7 i) 8)) 0xff))))
    (let [h (aclone ^longs init-h)
          w (long-array 64)
          blocks (quot total 64)]
      (dotimes [blk blocks]
        (let [off (* blk 64)]
          (dotimes [i 16]
            (let [b0 (bit-and (aget padded (+ off (* i 4))) 0xff)
                  b1 (bit-and (aget padded (+ off (* i 4) 1)) 0xff)
                  b2 (bit-and (aget padded (+ off (* i 4) 2)) 0xff)
                  b3 (bit-and (aget padded (+ off (* i 4) 3)) 0xff)]
              (aset w i (bit-or (bit-shift-left b0 24)
                                (bit-shift-left b1 16)
                                (bit-shift-left b2 8)
                                b3))))
          (loop [i 16]
            (when (< i 64)
              (let [v15 (aget w (- i 15))
                    v2 (aget w (- i 2))
                    s0 (bit-xor (rotr v15 7) (rotr v15 18) (unsigned-bit-shift-right v15 3))
                    s1 (bit-xor (rotr v2 17) (rotr v2 19) (unsigned-bit-shift-right v2 10))]
                (aset w i (bit-and (+ (aget w (- i 16)) s0 (aget w (- i 7)) s1) mask32)))
              (recur (inc i))))
          (loop [i 0
                 a (aget h 0) b (aget h 1) c (aget h 2) d (aget h 3)
                 e (aget h 4) f (aget h 5) g (aget h 6) hh (aget h 7)]
            (if (< i 64)
              (let [s1 (bit-xor (rotr e 6) (rotr e 11) (rotr e 25))
                    ch (bit-xor (bit-and e f) (bit-and (bit-xor e mask32) g))
                    t1 (bit-and (+ hh s1 ch (aget ^longs round-k i) (aget w i)) mask32)
                    s0 (bit-xor (rotr a 2) (rotr a 13) (rotr a 22))
                    maj (bit-xor (bit-and a b) (bit-and a c) (bit-and b c))
                    t2 (bit-and (+ s0 maj) mask32)]
                (recur (inc i)
                       (bit-and (+ t1 t2) mask32) a b c
                       (bit-and (+ d t1) mask32) e f g))
              (do
                (aset h 0 (bit-and (+ (aget h 0) a) mask32))
                (aset h 1 (bit-and (+ (aget h 1) b) mask32))
                (aset h 2 (bit-and (+ (aget h 2) c) mask32))
                (aset h 3 (bit-and (+ (aget h 3) d) mask32))
                (aset h 4 (bit-and (+ (aget h 4) e) mask32))
                (aset h 5 (bit-and (+ (aget h 5) f) mask32))
                (aset h 6 (bit-and (+ (aget h 6) g) mask32))
                (aset h 7 (bit-and (+ (aget h 7) hh) mask32)))))))
      (apply str (map #(format "%08x" %) h)))))

(defn reverse-string [s]
  (clojure.string/reverse s))

(defn interleave [^bytes a ^bytes b]
  (let [len-a (alength a)
        len-b (alength b)
        max-len (max len-a len-b)
        res (java.io.ByteArrayOutputStream.)]
    (dotimes [i max-len]
      (when (< i len-a) (.write res (aget a i)))
      (when (< i len-b) (.write res (aget b i))))
    (.toByteArray res)))

(def salts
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

(defn sha257sum [data-bytes]
  (let [final-buf (reduce (fn [buf i]
                            (let [hex (sha256 buf)
                                  prefix (subs hex 0 56)
                                  suffix (subs hex 56 64)
                                  rev-suffix (reverse-string suffix)
                                  intermediate (.getBytes (str prefix rev-suffix) "UTF-8")
                                  salt (.getBytes (nth salts (mod i 10)) "UTF-8")]
                              (interleave intermediate salt)))
                          data-bytes
                          (range 35))
        final-hex (sha256 final-buf)
        final-prefix (subs final-hex 0 56)
        final-suffix (subs final-hex 56 64)
        final-rev-suffix (reverse-string final-suffix)]
    (str final-prefix final-rev-suffix)))

(let [args *command-line-args*]
  (when (seq args)
    (let [buf (if (= (first args) "-f")
                (let [f (File. (second args))
                      ary (byte-array (.length f))]
                  (with-open [is (FileInputStream. f)]
                    (.read is ary))
                  ary)
                (.getBytes (first args) "UTF-8"))]
      (println (sha257sum buf)))))
