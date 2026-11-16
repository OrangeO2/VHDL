library ieee;
use ieee.std_logic_1164.all;

package mcpu_programs is
    subtype byte_t is std_logic_vector(7 downto 0);
    type ram_image is array (0 to 63) of byte_t;

    -- Decimal addresses. This is the unmodified course sram64kx8.dat.
    constant GCD_IMAGE : ram_image := (
         0 => x"3E",  -- NOR 62
         1 => x"14",  -- NOR 20
         2 => x"7F",  -- ADD 63
         3 => x"95",  -- STA 21
         4 => x"3E",  -- NOR 62
         5 => x"55",  -- ADD 21
         6 => x"53",  -- ADD 19
         7 => x"CC",  -- JCC 12
         8 => x"93",  -- STA 19
         9 => x"7E",  -- ADD 62
        10 => x"CE",  -- JCC 14
        11 => x"C4",  -- JCC 4
        12 => x"95",  -- STA 21
        13 => x"C6",  -- JCC 6
        14 => x"55",  -- ADD 21
        15 => x"3D",  -- NOR 61
        16 => x"94",  -- STA 20
        17 => x"D1",  -- JCC 17
        18 => x"D1",  -- JCC 17
        19 => x"09",  -- A = 9
        20 => x"0F",  -- B = 15
        21 => x"00",  -- scratch
        61 => x"00",  -- zero
        62 => x"FF",  -- all ones
        63 => x"01",  -- one
        others => x"00"
    );

    -- lcm(A,B) = (A / gcd) * B. Result is HIGH:LOW at addresses 55:54.
    constant LCM_IMAGE : ram_image := (
         0 => x"3E",  -- NOR FF   zero A or B: return zero
         1 => x"32",  -- NOR A
         2 => x"7F",  -- ADD ONE
         3 => x"C5",  -- JCC 5
         4 => x"ED",  -- JCC 45
         5 => x"3E",  -- NOR FF   form -B and check B for zero
         6 => x"33",  -- NOR B
         7 => x"7F",  -- ADD ONE
         8 => x"CA",  -- JCC 10
         9 => x"ED",  -- JCC 45
        10 => x"B5",  -- STA NEG  NEG = -B; X = A
        11 => x"3E",  -- NOR FF
        12 => x"72",  -- ADD A
        13 => x"B4",  -- STA X
        14 => x"3E",  -- NOR FF   GCD: same subtractive loop as the course image
        15 => x"75",  -- ADD NEG
        16 => x"74",  -- ADD X
        17 => x"D6",  -- JCC 22
        18 => x"B4",  -- STA X
        19 => x"7E",  -- ADD FF
        20 => x"D8",  -- JCC 24
        21 => x"CE",  -- JCC 14
        22 => x"B5",  -- STA NEG  negative difference: keep it for the next addition
        23 => x"D0",  -- JCC 16
        24 => x"75",  -- ADD NEG  ACC was FF; add NEG and ONE to form -gcd
        25 => x"7F",  -- ADD ONE
        26 => x"B5",  -- STA NEG
        27 => x"3E",  -- NOR FF   start division from the original A
        28 => x"72",  -- ADD A
        29 => x"B4",  -- STA X
        30 => x"3E",  -- NOR FF   subtract gcd once; if it borrows, the quotient is exhausted
        31 => x"75",  -- ADD NEG
        32 => x"74",  -- ADD X
        33 => x"ED",  -- JCC 45
        34 => x"B4",  -- STA X
        35 => x"3E",  -- NOR FF   add B to the 16-bit product for each successful subtraction
        36 => x"76",  -- ADD LOW
        37 => x"73",  -- ADD B
        38 => x"B6",  -- STA LOW
        39 => x"DE",  -- JCC 30
        40 => x"3E",  -- NOR FF   propagate carry to the high result byte
        41 => x"77",  -- ADD HIGH
        42 => x"7F",  -- ADD ONE
        43 => x"B7",  -- STA HIGH
        44 => x"DE",  -- JCC 30
        45 => x"3E",  -- NOR FF   leave the low result byte in ACC for the LEDs
        46 => x"76",  -- ADD LOW
        47 => x"EF",  -- JCC 47   stable final instruction
        50 => GCD_IMAGE(19), 51 => GCD_IMAGE(20),
        62 => x"FF", 63 => x"01",
        others => x"00"
    );

    -- Select the firmware to load after power-up or KEY2 reset.
    constant BOARD_IMAGE : ram_image := GCD_IMAGE;
end package;
