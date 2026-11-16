library ieee;
use ieee.std_logic_1164.all;

entity tb_thermometer is end entity;
architecture test of tb_thermometer is
    constant U : time := 40 ns; -- one bus microsecond = four test clock periods
    constant WAIT_US : positive := 200;
    signal clk : std_logic := '0';
    signal done : boolean := false;
    signal keys : std_logic_vector(3 downto 0) := "1101";
    signal dq, slave : std_logic := 'Z';
    signal mode_leds : std_logic_vector(2 downto 0);
    signal sck, rck, ser : std_logic;
    signal digits : std_logic_vector(47 downto 0);
    subtype octet is std_logic_vector(7 downto 0);
    type scratchpad is array (0 to 8) of octet;
begin
    clk <= not clk after 5 ns when not done else '0';
    dq <= 'H';
    dq <= slave;
    dut: entity work.thermometer(rtl) generic map (4, WAIT_US, 40, 1, 4)
        port map (clk, keys, dq, mode_leds, sck, rck, ser);
    monitor: entity work.hc595_monitor(test) port map (sck, rck, ser, digits);

    -- The slave reacts to actual DQ pulse lengths and checks all outgoing bytes.
    process
        procedure await_reset(answer : boolean := true) is
            variable t : time;
        begin
            wait until falling_edge(dq); t := now;
            wait until rising_edge(dq);
            assert now-t >= 480*U and now-t <= 960*U report "Invalid 1-Wire reset" severity failure;
            if answer then
                wait for 30*U; slave <= '0'; wait for 120*U; slave <= 'Z';
            end if;
        end procedure;
        procedure command(expected : octet) is
            variable t, duration : time;
            variable received : octet;
        begin
            for i in 0 to 7 loop
                wait until falling_edge(dq); t := now;
                wait until rising_edge(dq); duration := now-t;
                if duration <= 15*U then
                    assert duration >= U severity failure;
                    received(i) := '1';
                else
                    assert duration >= 60*U and duration <= 120*U severity failure;
                    received(i) := '0';
                end if;
            end loop;
            assert received = expected report "Wrong 1-Wire command or bit order" severity failure;
        end procedure;
        procedure configure is
        begin
            await_reset; command(x"CC"); command(x"4E"); command(x"4B"); command(x"46"); command(x"7F");
        end procedure;
        procedure measurement(low, high, check_byte : octet) is
            variable pad : scratchpad;
            variable started, t : time;
        begin
            pad := (low, high, x"4B", x"46", x"7F", x"FF", x"0C", x"10", check_byte);
            await_reset; command(x"CC"); command(x"44");
            started := now;
            wait until falling_edge(dq);
            assert now-started >= WAIT_US*U report "Read before conversion finished" severity failure;
            t := now; wait until rising_edge(dq); assert now-t >= 480*U severity failure;
            wait for 30*U; slave <= '0'; wait for 120*U; slave <= 'Z';
            command(x"CC"); command(x"BE");
            for b in pad'range loop
                for i in 0 to 7 loop
                    wait until falling_edge(dq); t := now;
                    wait until rising_edge(dq);
                    assert now-t >= U and now-t < 15*U report "Invalid read slot" severity failure;
                    wait for U;
                    if pad(b)(i) = '0' then slave <= '0'; end if;
                    wait for 48*U; slave <= 'Z';
                end loop;
            end loop;
        end procedure;
    begin
        wait until keys(1) = '1';
        configure;
        measurement(x"91", x"01", x"70"); -- +25.0625 C
        measurement(x"5E", x"FF", x"6A"); -- -10.125 C
        measurement(x"91", x"01", x"71"); -- corrupted CRC
        await_reset(false);               -- absent sensor during retry
        configure;
        measurement(x"D0", x"07", x"F4"); -- upper limit, +125 C
        measurement(x"90", x"FC", x"4F"); -- lower limit, -55 C
        wait;
    end process;

    process
        procedure press(i : natural) is
        begin
            keys(i) <= '0'; wait for 150 ns; keys(i) <= '1'; wait for 150 ns;
        end procedure;
        procedure expect(f : std_logic_vector(47 downto 0)) is
        begin
            if digits /= f then wait until digits = f for 12 ms; end if;
            assert digits = f report "Wrong temperature display" severity failure;
        end procedure;
    begin
        expect(x"404040404039");
        keys(1) <= '1';
        expect(x"005BED3F7D39"); -- 25.06C
        press(0); expect(x"000787060671"); -- 77.11F
        expect(x"0006CF077F71"); -- 13.78F, new sample
        press(0); expect(x"4006BF064F39"); -- -10.13C
        press(2); expect(x"005BED3F7D39"); assert mode_leds = "101" severity failure;
        press(2); expect(x"4006BF064F39"); assert mode_leds = "011" severity failure;
        press(3); press(2); press(2); -- both extrema now equal the negative sample
        assert mode_leds = "101" severity failure;
        expect(x"4006BF064F39");
        press(2); press(2); assert mode_leds = "110" severity failure;
        expect(x"404040404039"); -- CRC error
        wait for 6 ms;
        assert digits = x"404040404039" report "Absent sensor displayed a reading" severity failure;
        expect(x"065BED3F3F39"); -- 125.00C after reconnect
        press(0); expect(x"5B6D873F3F71"); -- 257.00F
        expect(x"407D873F3F71"); -- -67.00F
        keys(1) <= '0'; expect(x"404040404039");
        report "PASS thermometer: commands, CRC, disconnect/reconnect, signed C/F, limits, extrema, reset";
        done <= true; wait;
    end process;
end architecture;
