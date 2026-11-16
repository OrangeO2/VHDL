library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.mcpu_programs.all;

entity tb_mcpu is end entity;
architecture test of tb_mcpu is
    function inputs(image : ram_image; first, a, b : natural) return ram_image is
        variable result : ram_image := image;
    begin
        result(first) := std_logic_vector(to_unsigned(a, 8));
        result(first+1) := std_logic_vector(to_unsigned(b, 8));
        return result;
    end function;

    -- Independent arithmetic expectation for the firmware selected for the board.
    function board_result return byte_t is
        variable a, b, u, v, remainder, result : natural;
    begin
        if BOARD_IMAGE = LCM_IMAGE then
            a := to_integer(unsigned(BOARD_IMAGE(50)));
            b := to_integer(unsigned(BOARD_IMAGE(51)));
        else
            a := to_integer(unsigned(BOARD_IMAGE(19)));
            b := to_integer(unsigned(BOARD_IMAGE(20)));
        end if;
        u := a;
        v := b;
        while v /= 0 loop
            remainder := u mod v;
            u := v;
            v := remainder;
        end loop;
        result := u;
        if BOARD_IMAGE = LCM_IMAGE and u /= 0 then result := (a/u)*b; end if;
        return std_logic_vector(to_unsigned(result mod 256, 8));
    end function;
    type trial is record
        image : ram_image;
        last_pc, answer : natural;
    end record;
    subtype trial_index is natural range 0 to 7;
    type trials is array (trial_index) of trial;
    constant cases : trials := (
        (inputs(GCD_IMAGE, 19, 9, 15), 17, 3), (inputs(GCD_IMAGE, 19, 10, 15), 17, 5),
        (inputs(LCM_IMAGE, 50, 9, 15), 47, 45), (inputs(LCM_IMAGE, 50, 255, 254), 47, 64770),
        (inputs(LCM_IMAGE, 50, 0, 15), 47, 0), (inputs(LCM_IMAGE, 50, 9, 0), 47, 0),
        (inputs(LCM_IMAGE, 50, 11, 11), 47, 11), (inputs(LCM_IMAGE, 50, 1, 255), 47, 255)
    );
    type numbers is array (natural range <>) of natural;
    constant gcd_addr : numbers := (21, 21, 19, 21, 19, 20);
    constant gcd_data : numbers := (241, 250, 3, 253, 0, 3);
    signal clk : std_logic := '0';
    signal reset_n : std_logic := '0';
    signal done : boolean := false;
    signal passed : std_logic_vector(cases'range) := (others => '0');
    signal led_n : byte_t;
begin
    clk <= not clk after 5 ns when not done else '0';
    board: entity work.mcpu_board(rtl) port map (clk, reset_n, led_n);

    test_case: for i in trial_index generate
        signal addr : unsigned(5 downto 0);
        signal oe_n, we_n : std_logic;
        signal akku : std_logic_vector(8 downto 0);
    begin
        sys: entity work.cpu2system(rtl)
            generic map (IMAGE => cases(i).image)
            port map (clk, reset_n, akku, addr, oe_n, we_n);
        process (clk)
            variable write_count, stable, high_byte, low_byte : natural := 0;
            variable data : natural;
        begin
            if rising_edge(clk) then
                if reset_n = '0' then
                    passed(i) <= '0';
                    write_count := 0;
                    stable := 0;
                    high_byte := 0;
                    low_byte := 0;
                elsif passed(i) = '0' then
                    assert oe_n = '1' or we_n = '1' report "Bus read/write overlap" severity failure;
                    if we_n = '0' then
                        data := to_integer(unsigned(akku(7 downto 0)));
                        if i = 0 then
                            assert write_count < gcd_addr'length report "Extra GCD write" severity failure;
                            assert addr = gcd_addr(write_count) and data = gcd_data(write_count)
                                report "GCD write trace differs from the course program" severity failure;
                        end if;
                        write_count := write_count + 1;
                        if addr = 55 then high_byte := data; end if;
                        if addr = 54 then low_byte := data; end if;
                    end if;
                    if oe_n = '0' and addr = cases(i).last_pc then
                        stable := stable + 1;
                    else
                        stable := 0;
                    end if;
                    if stable = 4 then
                        assert unsigned(akku) = cases(i).answer mod 256
                            report "Wrong final accumulator in case " & integer'image(i) severity failure;
                        if cases(i).last_pc = 47 then
                            assert high_byte*256 + low_byte = cases(i).answer
                                report "Wrong 16-bit LCM product" severity failure;
                        elsif i = 0 then
                            assert write_count = gcd_addr'length report "Missing GCD write" severity failure;
                        end if;
                        passed(i) <= '1';
                    end if;
                end if;
            end if;
        end process;
    end generate;

    process
    begin
        for run in 1 to 2 loop
            reset_n <= '0';
            wait for 70 ns;
            assert led_n = x"FF" report "LEDs must be dark in reset" severity failure;
            reset_n <= '1';
            wait until passed = (passed'range => '1') for 300 us;
            assert passed = (passed'range => '1') report "Program failed to settle" severity failure;
            assert led_n = not board_result report "Board LEDs disagree with selected firmware" severity failure;
        end loop;
        report "PASS MCPU: original stores, changed operand, 16-bit LCM, zero inputs, reset replay and LEDs"
            severity note;
        done <= true;
        wait;
    end process;
end architecture;
