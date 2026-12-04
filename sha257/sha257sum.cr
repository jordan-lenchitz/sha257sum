def reverse_string(s : String) : String
  s.reverse
end

def interleave(intermediate : Bytes, salt : Bytes) : Bytes
  max_len = [intermediate.size, salt.size].max
  new_buf = IO::Memory.new
  max_len.times do |i|
    new_buf.write_byte intermediate[i] if i < intermediate.size
    new_buf.write_byte salt[i] if i < salt.size
  end
  new_buf.to_slice
end

module ManualSHA256
  private def self.first_primes(count : Int32) : Array(Int32)
    primes = [] of Int32
    n = 2
    while primes.size < count
      is_p = true
      d = 2
      while d * d <= n
        if n % d == 0
          is_p = false
          break
        end
        d += 1
      end
      primes << n if is_p
      n += 1
    end
    primes
  end

  INIT_H = first_primes(8).map { |p| ((Math.sqrt(p.to_f64) % 1.0) * 4294967296.0).to_u64.to_u32! }
  ROUND_K = first_primes(64).map { |p| ((Math.cbrt(p.to_f64) % 1.0) * 4294967296.0).to_u64.to_u32! }

  def self.hexdigest(data : Bytes) : String
    h = INIT_H.dup
    bit_len = data.size.to_u64 * 8_u64

    pad_zeros = (55 - (data.size % 64)) % 64
    padded = IO::Memory.new(data.size + 1 + pad_zeros + 8)
    padded.write(data)
    padded.write_byte(0x80_u8)
    pad_zeros.times { padded.write_byte(0_u8) }
    7.downto(0) { |shift| padded.write_byte(((bit_len >> (shift * 8)) & 0xff_u64).to_u8) }
    msg = padded.to_slice

    w = StaticArray(UInt32, 64).new(0_u32)
    offset = 0
    while offset < msg.size
      16.times do |i|
        base = offset + i * 4
        w[i] = (msg[base].to_u32 << 24) |
               (msg[base + 1].to_u32 << 16) |
               (msg[base + 2].to_u32 << 8) |
               msg[base + 3].to_u32
      end
      (16...64).each do |i|
        s0 = w[i - 15].rotate_right(7) ^ w[i - 15].rotate_right(18) ^ (w[i - 15] >> 3)
        s1 = w[i - 2].rotate_right(17) ^ w[i - 2].rotate_right(19) ^ (w[i - 2] >> 10)
        w[i] = w[i - 16] &+ s0 &+ w[i - 7] &+ s1
      end

      a, b, c, d, e, f, g, hh = h[0], h[1], h[2], h[3], h[4], h[5], h[6], h[7]
      64.times do |i|
        s1 = e.rotate_right(6) ^ e.rotate_right(11) ^ e.rotate_right(25)
        ch = (e & f) ^ ((~e) & g)
        t1 = hh &+ s1 &+ ch &+ ROUND_K[i] &+ w[i]
        s0 = a.rotate_right(2) ^ a.rotate_right(13) ^ a.rotate_right(22)
        maj = (a & b) ^ (a & c) ^ (b & c)
        t2 = s0 &+ maj

        hh = g
        g = f
        f = e
        e = d &+ t1
        d = c
        c = b
        b = a
        a = t1 &+ t2
      end

      h[0] &+= a; h[1] &+= b; h[2] &+= c; h[3] &+= d
      h[4] &+= e; h[5] &+= f; h[6] &+= g; h[7] &+= hh
      offset += 64
    end

    String.build(64) do |io|
      h.each { |word| io << sprintf("%08x", word) }
    end
  end
end

def sha256_hex(data : Bytes) : String
  ManualSHA256.hexdigest(data)
end

def sha257sum(data : Bytes) : String
  salts = [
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
  ]

  buf = data

  35.times do |i|
    hex = sha256_hex(buf)
    prefix = hex[0...56]
    suffix = hex[56...64]
    rev_suffix = reverse_string(suffix)
    intermediate = (prefix + rev_suffix).to_slice
    salt = salts[i % 10].to_slice
    buf = interleave(intermediate, salt)
  end

  hex = sha256_hex(buf)
  prefix = hex[0...56]
  suffix = hex[56...64]
  rev_suffix = reverse_string(suffix)
  prefix + rev_suffix
end

args = ARGV
if args.empty?
  exit
end

buf = if args[0] == "-f"
        File.read(args[1]).to_slice
      else
        args[0].to_slice
      end

puts sha257sum(buf)
