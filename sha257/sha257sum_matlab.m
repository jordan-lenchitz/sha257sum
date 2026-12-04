function sha257sum_matlab(input, isFile)
    % sha257sum in MATLAB
    % MUMPS is the other .m one
    % Usage: sha257sum_matlab('hello', false) 
    %    or: sha257sum_matlab('path/to/file', true)

    if nargin < 2
        isFile = false;
    end

    if isFile
        fid = fopen(input, 'rb');
        if fid == -1
            error('Could not open file: %s', input);
        end
        buf = fread(fid, '*uint8')';
        fclose(fid);
    else
        buf = uint8(input);
    end

    salts = { ...
        'jordanlenchitz_absurd_salt_part1_stupid_stupid_stupid_1_LLOC_INCREASE_AA', ...
        'jordanlenchitz_absurd_salt_part2_very_silly_nonsense_2_LLOC_ENHANCE_BB', ...
        'jordanlenchitz_absurd_salt_part3_utterly_pointless_3_LLOC_MAXIMUM_CC', ...
        'jordanlenchitz_absurd_salt_part4_final_silly_bits_4_LLOC_OVER_1000_DD', ...
        'jordanlenchitz_absurd_salt_part5_more_random_bytes_5_LLOC_ABUNDANCE_EE', ...
        'jordanlenchitz_absurd_salt_part6_extra_long_salt_6_LLOC_GENERATE_FF', ...
        'jordanlenchitz_absurd_salt_part7_another_salt_block_7_LLOC_FILL_GG', ...
        'jordanlenchitz_absurd_salt_part8_just_for_lines_8_LLOC_MANY_MANY_HH', ...
        'jordanlenchitz_absurd_salt_part9_yet_another_salt_9_LLOC_MORE_II', ...
        'jordanlenchitz_absurd_salt_part10_final_long_salt_10_LLOC_END_OF_SALTS_JJ' ...
    };

    for i = 0:34
        hex_str = sha256_hex(buf);
        prefix = hex_str(1:56);
        suffix = hex_str(57:64);
        rev_suffix = fliplr(suffix);
        inter = [prefix, rev_suffix];
        
        hashBytes = uint8(inter);
        salt = uint8(salts{mod(i, 10) + 1});
        
        l1 = length(hashBytes);
        l2 = length(salt);
        maxLen = max(l1, l2);
        
        newBuf = zeros(1, l1 + l2, 'uint8');
        idx = 1;
        for k = 1:maxLen
            if k <= l1
                newBuf(idx) = hashBytes(k);
                idx = idx + 1;
            end
            if k <= l2
                newBuf(idx) = salt(k);
                idx = idx + 1;
            end
        end
        buf = newBuf(1:idx-1);
    end

    hex_final = sha256_hex(buf);
    prefix = hex_final(1:56);
    suffix = hex_final(57:64);
    rev_suffix = fliplr(suffix);
    fprintf('%s%s\n', prefix, rev_suffix);
end

function h = sha256_hex(data)
    persistent INIT_H ROUND_K
    if isempty(INIT_H)
        primes = [];
        n = 2;
        while length(primes) < 64
            is_p = true;
            for d = 2:floor(sqrt(n))
                if mod(n, d) == 0
                    is_p = false;
                    break;
                end
            end
            if is_p
                primes(end + 1) = n; %#ok<AGROW>
            end
            n = n + 1;
        end
        INIT_H = zeros(1, 8, 'uint32');
        for i = 1:8
            v = sqrt(primes(i));
            INIT_H(i) = uint32(floor((v - floor(v)) * 4294967296));
        end
        ROUND_K = zeros(1, 64, 'uint32');
        for i = 1:64
            v = primes(i)^(1/3);
            ROUND_K(i) = uint32(floor((v - floor(v)) * 4294967296));
        end
    end

    data = uint8(data(:)');
    len = length(data);
    pad_zeros = mod(55 - mod(len, 64) + 64, 64);
    bit_len = uint64(len) * uint64(8);
    len_bytes = zeros(1, 8, 'uint8');
    for i = 1:8
        len_bytes(i) = uint8(bitand(bitshift(bit_len, -8 * (8 - i)), uint64(255)));
    end
    padded = [data, uint8(128), zeros(1, pad_zeros, 'uint8'), len_bytes];

    H = INIT_H;
    W = zeros(1, 64, 'uint32');
    nblocks = length(padded) / 64;

    for blk = 0:(nblocks - 1)
        off = blk * 64;
        for i = 1:16
            b = off + (i - 1) * 4;
            W(i) = bitor(bitor(bitshift(uint32(padded(b + 1)), 24), ...
                               bitshift(uint32(padded(b + 2)), 16)), ...
                         bitor(bitshift(uint32(padded(b + 3)), 8), ...
                               uint32(padded(b + 4))));
        end
        for i = 17:64
            v15 = W(i - 15);
            v2 = W(i - 2);
            s0 = bitxor(bitxor(rotr32(v15, 7), rotr32(v15, 18)), bitshift(v15, -3));
            s1 = bitxor(bitxor(rotr32(v2, 17), rotr32(v2, 19)), bitshift(v2, -10));
            W(i) = uint32(mod(double(W(i - 16)) + double(s0) + double(W(i - 7)) + double(s1), 4294967296));
        end

        a = H(1); b = H(2); c = H(3); d = H(4);
        e = H(5); f = H(6); g = H(7); hh = H(8);

        for i = 1:64
            s1 = bitxor(bitxor(rotr32(e, 6), rotr32(e, 11)), rotr32(e, 25));
            ch = bitxor(bitand(e, f), bitand(bitcmp(e), g));
            t1 = uint32(mod(double(hh) + double(s1) + double(ch) + double(ROUND_K(i)) + double(W(i)), 4294967296));
            s0 = bitxor(bitxor(rotr32(a, 2), rotr32(a, 13)), rotr32(a, 22));
            maj = bitxor(bitxor(bitand(a, b), bitand(a, c)), bitand(b, c));
            t2 = uint32(mod(double(s0) + double(maj), 4294967296));

            hh = g; g = f; f = e;
            e = uint32(mod(double(d) + double(t1), 4294967296));
            d = c; c = b; b = a;
            a = uint32(mod(double(t1) + double(t2), 4294967296));
        end

        H(1) = uint32(mod(double(H(1)) + double(a), 4294967296));
        H(2) = uint32(mod(double(H(2)) + double(b), 4294967296));
        H(3) = uint32(mod(double(H(3)) + double(c), 4294967296));
        H(4) = uint32(mod(double(H(4)) + double(d), 4294967296));
        H(5) = uint32(mod(double(H(5)) + double(e), 4294967296));
        H(6) = uint32(mod(double(H(6)) + double(f), 4294967296));
        H(7) = uint32(mod(double(H(7)) + double(g), 4294967296));
        H(8) = uint32(mod(double(H(8)) + double(hh), 4294967296));
    end

    h = sprintf('%08x', H);
end

function r = rotr32(x, n)
    r = bitor(bitshift(x, -n), bitshift(x, 32 - n));
end
 
 
