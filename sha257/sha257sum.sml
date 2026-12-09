structure Sha257 = struct
  structure W = Word32
  structure W8 = Word8
  structure V = Word8Vector
  structure A = Array

  val hInit : W.word vector = Vector.fromList [
    0wx6a09e667, 0wxbb67ae85, 0wx3c6ef372, 0wxa54ff53a,
    0wx510e527f, 0wx9b05688c, 0wx1f83d9ab, 0wx5be0cd19
  ]

  val kConst : W.word vector = Vector.fromList [
    0wx428a2f98, 0wx71374491, 0wxb5c0fbcf, 0wxe9b5dba5, 0wx3956c25b, 0wx59f111f1, 0wx923f82a4, 0wxab1c5ed5,
    0wxd807aa98, 0wx12835b01, 0wx243185be, 0wx550c7dc3, 0wx72be5d74, 0wx80deb1fe, 0wx9bdc06a7, 0wxc19bf174,
    0wxe49b69c1, 0wxefbe4786, 0wx0fc19dc6, 0wx240ca1cc, 0wx2de92c6f, 0wx4a7484aa, 0wx5cb0a9dc, 0wx76f988da,
    0wx983e5152, 0wxa831c66d, 0wxb00327c8, 0wxbf597fc7, 0wxc6e00bf3, 0wxd5a79147, 0wx06ca6351, 0wx14292967,
    0wx27b70a85, 0wx2e1b2138, 0wx4d2c6dfc, 0wx53380d13, 0wx650a7354, 0wx766a0abb, 0wx81c2c92e, 0wx92722c85,
    0wxa2bfe8a1, 0wxa81a664b, 0wxc24b8b70, 0wxc76c51a3, 0wxd192e819, 0wxd6990624, 0wxf40e3585, 0wx106aa070,
    0wx19a4c116, 0wx1e376c08, 0wx2748774c, 0wx34b0bcb5, 0wx391c0cb3, 0wx4ed8aa4a, 0wx5b9cca4f, 0wx682e6ff3,
    0wx748f82ee, 0wx78a5636f, 0wx84c87814, 0wx8cc70208, 0wx90befffa, 0wxa4506ceb, 0wxbef9a3f7, 0wxc67178f2
  ]

  val salts : V.vector vector = Vector.fromList (List.map Byte.stringToBytes [
    "jordanlenchitz_absurd_salt_part1_stupid_stupid_stupid_1_LLOC_INCREASE_AA",
    "jordanlenchitz_absurd_salt_part2_very_silly_nonsense_2_LLOC_ENHANCE_BB",
    "jordanlenchitz_absurd_salt_part3_utterly_pointless_3_LLOC_MAXIMUM_CC",
    "jordanlenchitz_absurd_salt_part4_final_silly_bits_4_LLOC_OVER_1000_DD",
    "jordanlenchitz_absurd_salt_part5_more_random_bytes_5_LLOC_ABUNDANCE_EE",
    "jordanlenchitz_absurd_salt_part6_extra_long_salt_6_LLOC_GENERATE_FF",
    "jordanlenchitz_absurd_salt_part7_another_salt_block_7_LLOC_FILL_GG",
    "jordanlenchitz_absurd_salt_part8_just_for_lines_8_LLOC_MANY_MANY_HH",
    "jordanlenchitz_absurd_salt_part9_yet_another_salt_9_LLOC_MORE_II",
    "jordanlenchitz_absurd_salt_part10_final_long_salt_10_LLOC_END_OF_SALTS_JJ"
  ])

  fun rotr (x : W.word, n : Word.word) : W.word =
    W.orb (W.>> (x, n), W.<< (x, Word.- (0w32, n)))

  fun b2w (b : W8.word) : W.word = W.fromLargeWord (W8.toLargeWord b)

  fun wordToHex (w : W.word) : string =
    let
      val digits = "0123456789abcdef"
      fun nibble i =
        let
          val shift = Word.fromInt ((7 - i) * 4)
          val idx = W.toInt (W.andb (W.>> (w, shift), 0wxF))
        in
          String.sub (digits, idx)
        end
    in
      CharVector.tabulate (8, nibble)
    end

  fun sha256Hex (data : V.vector) : string =
    let
      val len = V.length data
      val bitLen = Word64.* (Word64.fromInt len, 0w8)
      val padZeros = (55 - (len mod 64) + 64) mod 64
      val total = len + 1 + padZeros + 8
      fun msgByte i =
        if i < len then V.sub (data, i)
        else if i = len then 0wx80
        else if i < total - 8 then 0wx0
        else
          let
            val shift = Word.fromInt ((total - 1 - i) * 8)
          in
            W8.fromLargeWord (Word64.toLargeWord (Word64.andb (Word64.>> (bitLen, shift), 0wxFF)))
          end
      val msg = V.tabulate (total, msgByte)
      val h = A.tabulate (8, fn i => Vector.sub (hInit, i))
      val w = A.array (64, 0w0 : W.word)

      fun processBlock offset =
        if offset >= total then ()
        else
          let
            fun loadW i =
              if i = 16 then ()
              else
                let
                  val base = offset + i * 4
                  val v =
                    W.orb (W.<< (b2w (V.sub (msg, base)), 0w24),
                    W.orb (W.<< (b2w (V.sub (msg, base + 1)), 0w16),
                    W.orb (W.<< (b2w (V.sub (msg, base + 2)), 0w8),
                           b2w (V.sub (msg, base + 3)))))
                in
                  A.update (w, i, v);
                  loadW (i + 1)
                end

            fun extendW i =
              if i = 64 then ()
              else
                let
                  val w15 = A.sub (w, i - 15)
                  val w2 = A.sub (w, i - 2)
                  val s0 = W.xorb (W.xorb (rotr (w15, 0w7), rotr (w15, 0w18)), W.>> (w15, 0w3))
                  val s1 = W.xorb (W.xorb (rotr (w2, 0w17), rotr (w2, 0w19)), W.>> (w2, 0w10))
                in
                  A.update (w, i, W.+ (W.+ (A.sub (w, i - 16), s0), W.+ (A.sub (w, i - 7), s1)));
                  extendW (i + 1)
                end

            fun compress (i, a, b, c, d, e, f, g, hh) =
              if i = 64 then
                (A.update (h, 0, W.+ (A.sub (h, 0), a));
                 A.update (h, 1, W.+ (A.sub (h, 1), b));
                 A.update (h, 2, W.+ (A.sub (h, 2), c));
                 A.update (h, 3, W.+ (A.sub (h, 3), d));
                 A.update (h, 4, W.+ (A.sub (h, 4), e));
                 A.update (h, 5, W.+ (A.sub (h, 5), f));
                 A.update (h, 6, W.+ (A.sub (h, 6), g));
                 A.update (h, 7, W.+ (A.sub (h, 7), hh)))
              else
                let
                  val s1 = W.xorb (W.xorb (rotr (e, 0w6), rotr (e, 0w11)), rotr (e, 0w25))
                  val ch = W.xorb (W.andb (e, f), W.andb (W.notb e, g))
                  val t1 = W.+ (W.+ (W.+ (W.+ (hh, s1), ch), Vector.sub (kConst, i)), A.sub (w, i))
                  val s0 = W.xorb (W.xorb (rotr (a, 0w2), rotr (a, 0w13)), rotr (a, 0w22))
                  val maj = W.xorb (W.xorb (W.andb (a, b), W.andb (a, c)), W.andb (b, c))
                  val t2 = W.+ (s0, maj)
                in
                  compress (i + 1, W.+ (t1, t2), a, b, c, W.+ (d, t1), e, f, g)
                end
          in
            loadW 0;
            extendW 16;
            compress (0, A.sub (h, 0), A.sub (h, 1), A.sub (h, 2), A.sub (h, 3),
                         A.sub (h, 4), A.sub (h, 5), A.sub (h, 6), A.sub (h, 7));
            processBlock (offset + 64)
          end
    in
      processBlock 0;
      String.concat (List.tabulate (8, fn i => wordToHex (A.sub (h, i))))
    end

  fun reverseLast8 (hex : string) : string =
    let
      val prefix = String.substring (hex, 0, 56)
      val suffix = String.implode (List.rev (String.explode (String.substring (hex, 56, 8))))
    in
      prefix ^ suffix
    end

  fun interleave (a : V.vector, b : V.vector) : V.vector =
    let
      val la = V.length a
      val lb = V.length b
      val maxLen = Int.max (la, lb)
      fun loop i acc =
        if i = maxLen then V.fromList (List.rev acc)
        else
          let
            val acc1 = if i < la then V.sub (a, i) :: acc else acc
            val acc2 = if i < lb then V.sub (b, i) :: acc1 else acc1
          in
            loop (i + 1) acc2
          end
    in
      loop 0 []
    end

  fun compute (data : V.vector) : string =
    let
      fun rounds 35 buf = reverseLast8 (sha256Hex buf)
        | rounds i buf =
            let
              val modHex = reverseLast8 (sha256Hex buf)
              val nextBuf = interleave (Byte.stringToBytes modHex, Vector.sub (salts, i mod 10))
            in
              rounds (i + 1) nextBuf
            end
    in
      rounds 0 data
    end

  fun main () =
    case CommandLine.arguments () of
      [] => ()
    | ["-f", path] =>
        let
          val ins = BinIO.openIn path
          val data = BinIO.inputAll ins
          val _ = BinIO.closeIn ins
        in
          print (compute data ^ "\n")
        end
    | (arg :: _) =>
        print (compute (Byte.stringToBytes arg) ^ "\n")
end

val _ = Sha257.main ()
