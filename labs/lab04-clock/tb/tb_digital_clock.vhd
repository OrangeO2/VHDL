library ieee;
use ieee.std_logic_1164.all;

entity tb_digital_clock is end entity;
architecture test of tb_digital_clock is
    signal clk, sw1 : std_logic := '0';
    signal done : boolean := false;
    signal keys : std_logic_vector(3 downto 0) := "1101";
    signal leds : std_logic_vector(3 downto 0);
    signal pm_n, sck, rck, ser : std_logic;
    signal digits : std_logic_vector(47 downto 0);
begin
    clk <= not clk after 5 ns when not done else '0';
    dut: entity work.digital_clock(rtl) generic map (1000, 40, 1, 4)
        port map (clk, sw1, keys, leds, pm_n, sck, rck, ser);
    monitor: entity work.hc595_monitor(test) port map (sck, rck, ser, digits);
    process
        procedure press(i : natural) is
        begin
            keys(i) <= '0'; wait for 110 ns; keys(i) <= '1'; wait for 110 ns;
        end procedure;
        procedure expect(frame : std_logic_vector(47 downto 0)) is
        begin
            if digits /= frame then wait until digits = frame for 15 us; end if;
            assert digits = frame report "Unexpected six-digit clock display" severity failure;
        end procedure;
        variable rollover : time;
    begin
        expect(x"3FBF3FBF3FBF"); -- 00.00.00.
        keys(1) <= '1'; wait for 100 ns;
        keys(0) <= '0'; wait for 20 ns; keys(0) <= '1'; wait for 90 ns;
        assert leds = "1110" report "Contact bounce changed mode" severity failure;
        press(0); assert leds = "1101" severity failure;
        keys(3) <= '0'; wait for 6 us; keys(3) <= '1'; wait for 110 ns;
        expect(x"5BCF00800080"); -- long press decrements hour once to 23
        press(2); expect(x"3FBF00800080");
        press(3); press(0); assert leds = "1011" severity failure;
        press(3); expect(x"00806DEF0080");
        press(0); assert leds = "0111" severity failure;
        press(3); expect(x"008000806DEF");
        sw1 <= '1'; press(0);
        assert leds = "1110" and pm_n = '0' report "12-hour PM indicator" severity failure;
        expect(x"06866DEF6DEF"); -- 11.59.59. PM
        expect(x"06DB3FBF3FBF"); -- 12.00.00. AM
        assert pm_n = '1' severity failure;
        sw1 <= '0'; expect(x"3FBF3FBF3FBF");
        expect(x"3FBF3FBF3F86");
        rollover := now;
        expect(x"3FBF3FBF3FDB");
        assert now-rollover >= 9 us and now-rollover <= 12 us
            report "Second length at latched display" severity failure;
        press(0); keys(1) <= '0';
        expect(x"3FBF3FBF3FBF"); assert leds = "1110" severity failure;
        keys(1) <= '1'; wait for 100 ns; press(0);
        for i in 1 to 9 loop press(2); end loop;
        expect(x"3FEF00800080"); -- 09 -> 10 across BCD digits
        press(2); expect(x"06BF00800080");
        for i in 11 to 20 loop press(2); end loop;
        expect(x"5BBF00800080");
        sw1 <= '1'; press(0); press(0); press(0);
        expect(x"3FFF3FBF3FBF"); -- 20:00 -> 08:00 PM
        assert pm_n = '0' severity failure;
        report "PASS clock: 595 frames, decimal points, debounce, adjust, midnight, AM/PM, reset";
        done <= true; wait;
    end process;
end architecture;
