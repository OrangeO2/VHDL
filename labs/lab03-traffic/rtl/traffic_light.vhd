library ieee;
use ieee.std_logic_1164.all;

entity traffic_light is
    generic (
        SECOND_CLOCKS : positive := 12_000_000;
        MAIN_SECONDS  : positive := 8;
        SIDE_SECONDS  : positive := 4; -- side road in asymmetric mode
        AMBER_SECONDS : positive := 1
    );
    port (
        clk, reset_n, sw1, sw2 : in std_logic;
        rgb_main_n, rgb_side_n : out std_logic_vector(0 to 2); -- R G B, active low
        seg_l, seg_r           : out std_logic_vector(0 to 7); -- a..g, dp
        dig_l_n, dig_r_n       : out std_logic
    );
end entity;

architecture rtl of traffic_light is
    type phase_t is (main_green, main_amber, side_green, side_amber, flash, all_red);
    signal phase : phase_t := main_green;
    signal remaining : natural range 1 to 9 := MAIN_SECONDS;
    signal subsecond : natural range 0 to SECOND_CLOCKS-1 := 0;
    signal mode_meta, mode_sync, active_mode : std_logic_vector(1 downto 0) := "00";
    signal reset_meta, reset_sync_n : std_logic := '1';

    subtype rgb is std_logic_vector(0 to 2);
    constant RED   : rgb := "011";
    constant GREEN : rgb := "101";
    constant AMBER : rgb := "001";
    constant DARK  : rgb := "111";
    subtype segments is std_logic_vector(0 to 7);
    type digit_font is array (1 to 9) of segments;
    constant FONT : digit_font := (
        "01100000", "11011010", "11110010", "01100110", "10110110",
        "10111110", "11100000", "11111110", "11110110"
    );
    constant DASH : segments := "00000010";
begin
    assert MAIN_SECONDS + AMBER_SECONDS <= 9 and SIDE_SECONDS + AMBER_SECONDS <= 9
        report "Green plus amber must fit the red road's single digit" severity failure;
    assert SECOND_CLOCKS >= 2 report "Flash needs at least two clocks per second" severity failure;

    process (clk)
    begin
        if rising_edge(clk) then
            mode_meta <= sw1 & sw2;
            mode_sync <= mode_meta;
            reset_meta <= reset_n;
            reset_sync_n <= reset_meta;
        end if;
    end process;

    -- Changes of mode and reset restart the selected program on a full second.
    process (clk)
    begin
        if rising_edge(clk) then
            active_mode <= mode_sync;
            if reset_sync_n = '0' or active_mode /= mode_sync then
                subsecond <= 0;
                remaining <= 1;
                case mode_sync is
                    when "10"   => phase <= flash;
                    when "11"   => phase <= all_red;
                    when others =>
                        phase <= main_green;
                        remaining <= MAIN_SECONDS;
                end case;
            elsif subsecond = SECOND_CLOCKS-1 then
                subsecond <= 0;
                if remaining > 1 then
                    remaining <= remaining - 1;
                else
                    case phase is
                        when main_green =>
                            phase <= main_amber;
                            remaining <= AMBER_SECONDS;
                        when main_amber =>
                            phase <= side_green;
                            if active_mode = "01" then
                                remaining <= SIDE_SECONDS;
                            else
                                remaining <= MAIN_SECONDS;
                            end if;
                        when side_green =>
                            phase <= side_amber;
                            remaining <= AMBER_SECONDS;
                        when side_amber =>
                            phase <= main_green;
                            remaining <= MAIN_SECONDS;
                        when flash | all_red => null;
                    end case;
                end if;
            else
                subsecond <= subsecond + 1;
            end if;
        end if;
    end process;

    dig_l_n <= '0';
    dig_r_n <= '0';
    process (phase, remaining, subsecond)
    begin
        rgb_main_n <= RED;
        rgb_side_n <= RED;
        seg_l <= FONT(remaining);
        seg_r <= FONT(remaining);
        case phase is
            when main_green =>
                rgb_main_n <= GREEN;
                seg_r <= FONT(remaining + AMBER_SECONDS);
            when main_amber =>
                rgb_main_n <= AMBER;
            when side_green =>
                rgb_side_n <= GREEN;
                seg_l <= FONT(remaining + AMBER_SECONDS);
            when side_amber =>
                rgb_side_n <= AMBER;
            when flash =>
                if subsecond < SECOND_CLOCKS/2 then
                    rgb_main_n <= AMBER;
                    rgb_side_n <= AMBER;
                else
                    rgb_main_n <= DARK;
                    rgb_side_n <= DARK;
                end if;
                seg_l <= DASH;
                seg_r <= DASH;
            when all_red =>
                seg_l <= DASH;
                seg_r <= DASH;
        end case;
    end process;
end architecture;
