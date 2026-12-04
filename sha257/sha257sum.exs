defmodule SHA257sum do
  import Bitwise

  @mask32 0xFFFFFFFF

  defp prime?(2), do: true
  defp prime?(n) when n < 2 or rem(n, 2) == 0, do: false
  defp prime?(n) do
    limit = :math.sqrt(n) |> trunc()
    not Enum.any?(3..limit//2, fn d -> rem(n, d) == 0 end)
  end

  defp first_primes(count) do
    Stream.iterate(2, &(&1 + 1))
    |> Stream.filter(&prime?/1)
    |> Enum.take(count)
  end

  defp frac_u32(val) do
    frac = val - Float.floor(val)
    trunc(frac * 4_294_967_296.0) &&& @mask32
  end

  defp init_h do
    first_primes(8) |> Enum.map(&frac_u32(:math.sqrt(&1))) |> List.to_tuple()
  end

  defp round_k do
    first_primes(64) |> Enum.map(&frac_u32(:math.pow(&1, 1.0 / 3.0))) |> List.to_tuple()
  end

  defp rotr(x, n) do
    ((x >>> n) ||| (x <<< (32 - n))) &&& @mask32
  end

  defp pad_message(data) do
    len = byte_size(data)
    bit_len = len * 8
    pad_zeros = rem(55 - rem(len, 64) + 64, 64)
    <<data::binary, 0x80, 0::size(pad_zeros * 8), bit_len::64-unsigned-big>>
  end

  defp expand_schedule(block) do
    w0 = for <<word::32-unsigned-big <- block>>, do: word
    Enum.reduce(16..63, :array.from_list(w0), fn i, arr ->
      v15 = :array.get(i - 15, arr)
      v2 = :array.get(i - 2, arr)
      s0 = rotr(v15, 7) ^^^ rotr(v15, 18) ^^^ (v15 >>> 3)
      s1 = rotr(v2, 17) ^^^ rotr(v2, 19) ^^^ (v2 >>> 10)
      val = (:array.get(i - 16, arr) + s0 + :array.get(i - 7, arr) + s1) &&& @mask32
      :array.set(i, val, arr)
    end)
  end

  defp compress(block, {h0, h1, h2, h3, h4, h5, h6, h7}, k_tuple) do
    w = expand_schedule(block)

    {a, b, c, d, e, f, g, hh} =
      Enum.reduce(0..63, {h0, h1, h2, h3, h4, h5, h6, h7}, fn i, {a, b, c, d, e, f, g, hh} ->
        s1 = rotr(e, 6) ^^^ rotr(e, 11) ^^^ rotr(e, 25)
        ch = (e &&& f) ^^^ (bnot(e) &&& @mask32 &&& g)
        t1 = (hh + s1 + ch + elem(k_tuple, i) + :array.get(i, w)) &&& @mask32
        s0 = rotr(a, 2) ^^^ rotr(a, 13) ^^^ rotr(a, 22)
        maj = (a &&& b) ^^^ (a &&& c) ^^^ (b &&& c)
        t2 = (s0 + maj) &&& @mask32

        {(t1 + t2) &&& @mask32, a, b, c, (d + t1) &&& @mask32, e, f, g}
      end)

    {
      (h0 + a) &&& @mask32,
      (h1 + b) &&& @mask32,
      (h2 + c) &&& @mask32,
      (h3 + d) &&& @mask32,
      (h4 + e) &&& @mask32,
      (h5 + f) &&& @mask32,
      (h6 + g) &&& @mask32,
      (h7 + hh) &&& @mask32
    }
  end

  defp process_blocks(<<>>, state, _k), do: state

  defp process_blocks(<<block::binary-size(64), rest::binary>>, state, k) do
    process_blocks(rest, compress(block, state, k), k)
  end

  def sha256(data) do
    padded = pad_message(data)
    final_state = process_blocks(padded, init_h(), round_k())

    final_state
    |> Tuple.to_list()
    |> Enum.map_join(fn w ->
      w |> Integer.to_string(16) |> String.pad_leading(8, "0") |> String.downcase()
    end)
  end

  def interleave(bytes_a, bytes_b) do
    len_a = byte_size(bytes_a)
    len_b = byte_size(bytes_b)
    max_len = max(len_a, len_b)

    Enum.reduce(0..(max_len - 1), <<>>, fn i, acc ->
      acc = if i < len_a, do: acc <> binary_part(bytes_a, i, 1), else: acc
      if i < len_b, do: acc <> binary_part(bytes_b, i, 1), else: acc
    end)
  end

  def reverse_string(s) do
    s |> String.reverse()
  end

  def sha257sum(data) do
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

    Enum.reduce(0..34, data, fn i, buf ->
      hex = sha256(buf)
      prefix = String.slice(hex, 0..55)
      suffix = String.slice(hex, 56..63)
      rev_suffix = reverse_string(suffix)
      intermediate = prefix <> rev_suffix
      salt = Enum.at(salts, rem(i, 10))
      interleave(intermediate, salt)
    end)
    |> (fn final_buf ->
      hex = sha256(final_buf)
      prefix = String.slice(hex, 0..55)
      suffix = String.slice(hex, 56..63)
      rev_suffix = reverse_string(suffix)
      prefix <> rev_suffix
    end).()
  end
end

args = System.argv()

case args do
  ["-f", path] ->
    File.read!(path) |> SHA257sum.sha257sum() |> IO.puts()
  [str] ->
    str |> SHA257sum.sha257sum() |> IO.puts()
  _ ->
    :ok
end
