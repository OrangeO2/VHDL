library ieee;
use ieee.std_logic_1164.all;

entity tb_traffic_light is end entity;

architecture test of tb_traffic_light is
    constant TICKS : positive := 10; -- one model second
    signal clk : std_logic := '0';
    signal done : boolean := false;
    signal reset_n : std_logic := '0';
    signal switches : std_logic_vector(1 downto 0) := "00";
    signal main, side : std_logic_vector(0 to 2);
    signal left_seg, right_seg : std_logic_vector(0 to 7);
    signal left_en_n, right_en_n : std_logic;

    subtype rgb is std_logic_vector(0 to 2);
    constant RED : rgb := "011";
    constant GREEN : rgb := "101";
    constant YELLOW : rgb := "001";
    constant OFF : rgb := "111";
    -- Index 0 denotes the horizontal dash used when there is no countdown.
    type glyphs is array (0 to 9) of std_logic_vector(0 to 7);
    constant GLYPH : glyphs := (x"02", x"60", x"DA", x"F2", x"66", x"B6",
                                x"BE", x"E0", x"FE", x"F6");
begin
    clk <= not clk after 5 ns when not done else '0';
    dut: entity work.traffic_light(rtl)
        generic map (SECOND_CLOCKS => TICKS)
        port map (clk, reset_n, switches(1), switches(0), main, side,
                  left_seg, right_seg, left_en_n, right_en_n);

    process
        procedure tick(n : positive := 1) is
        begin
            for i in 1 to n loop wait until falling_edge(clk); end loop;
        end procedure;

        procedure expect(major, minor : rgb; l, r : natural) is
        begin
            assert main = major and side = minor report "Wrong RGB lamp pair" severity failure;
            assert left_en_n = '0' and right_en_n = '0' report "Digit disabled" severity failure;
            assert left_seg = GLYPH(l) report "Expected left digit " & integer'image(l) severity failure;
            assert right_seg = GLYPH(r) report "Expected right digit " & integer'image(r) severity failure;
        end procedure;

        procedure hold(major, minor : rgb; l, r : natural; n : positive := TICKS) is
        begin
            for i in 1 to n loop
                expect(major, minor, l, r);
                tick;
            end loop;
        end procedure;

        procedure cycle(side_seconds : positive) is
        begin
            for n in 8 downto 1 loop hold(GREEN, RED, n, n+1); end loop;
            hold(YELLOW, RED, 1, 1);
            for n in side_seconds downto 1 loop hold(RED, GREEN, n+1, n); end loop;
            hold(RED, YELLOW, 1, 1);
            expect(GREEN, RED, 8, 9);
        end procedure;

        procedure select_mode(m : std_logic_vector(1 downto 0)) is
        begin
            switches <= m;
            tick(3); -- two input synchronizer stages, then the controller accepts it
        end procedure;
    begin
        tick(4);
        hold(GREEN, RED, 8, 9, 2*TICKS);
        reset_n <= '1';
        tick(2);
        cycle(8);
        tick(4*TICKS+3);
        select_mode("01");
        cycle(4);
        tick(9*TICKS+4); -- reset while the side road is green
        expect(RED, GREEN, 5, 4);
        reset_n <= '0';
        tick(3);
        hold(GREEN, RED, 8, 9, 2*TICKS);
        reset_n <= '1';
        tick(2);
        cycle(4);

        select_mode("10");
        for i in 1 to 3 loop
            hold(YELLOW, YELLOW, 0, 0, TICKS/2);
            hold(OFF, OFF, 0, 0, TICKS/2);
        end loop;
        tick(TICKS/2+1);
        reset_n <= '0';
        tick(3);
        hold(YELLOW, YELLOW, 0, 0, 2*TICKS);
        reset_n <= '1';
        tick(2);
        hold(YELLOW, YELLOW, 0, 0, TICKS/2);
        hold(OFF, OFF, 0, 0, TICKS/2);
        select_mode("11");
        hold(RED, RED, 0, 0, 3*TICKS);
        select_mode("00");
        cycle(8);
        report "PASS traffic: 8/8 and 8/4, amber, both displays, flash, all-red, reset and restart"
            severity note;
        done <= true;
        wait;
    end process;
end architecture;
