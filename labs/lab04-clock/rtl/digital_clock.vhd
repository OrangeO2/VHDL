library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.base_display.all;

entity digital_clock is
    generic (SECOND_CLOCKS : positive := 12_000_000; SLOT_CLOCKS : positive := 12_000;
             SAMPLE_CLOCKS : positive := 12_000; STABLE_SAMPLES : positive := 20);
    port (clk, sw1 : in std_logic; key_n : in std_logic_vector(3 downto 0);
          mode_led_n : out std_logic_vector(3 downto 0); pm_led_n, sck, rck, ser : out std_logic);
end entity;

architecture rtl of digital_clock is
    type mode_t is (normal, set_hour, set_minute, set_second);
    signal mode : mode_t := normal;
    subtype bcd_pair is unsigned(7 downto 0);
    signal hours, minutes, seconds : bcd_pair := x"00";
    signal divider : natural range 0 to SECOND_CLOCKS-1 := 0;
    signal sw_meta, twelve_hour : std_logic := '0';
    signal reset : std_logic;
    signal press : std_logic_vector(3 downto 0);
    signal frame : display_frame;

    function adjust(value, maximum : bcd_pair; up : boolean) return bcd_pair is
    begin
        if up then
            if value = maximum then return x"00"; end if;
            if value(3 downto 0) = 9 then return value+7; end if;
            return value+1;
        else
            if value = 0 then return maximum; end if;
            if value(3 downto 0) = 0 then return value-7; end if;
            return value-1;
        end if;
    end function;
begin
    keys: entity work.board_keys(rtl) generic map (SAMPLE_CLOCKS, STABLE_SAMPLES)
        port map (clk, key_n, reset, press);
    display: entity work.display_595(rtl) generic map (SLOT_CLOCKS)
        port map (clk, frame, sck, rck, ser);
    process (clk)
    begin
        if rising_edge(clk) then
            sw_meta <= sw1;
            twelve_hour <= sw_meta;
            if reset = '1' then
                mode <= normal;
                hours <= x"00"; minutes <= x"00"; seconds <= x"00"; divider <= 0;
            elsif press(0) = '1' then
                divider <= 0;
                case mode is
                    when normal => mode <= set_hour;
                    when set_hour => mode <= set_minute;
                    when set_minute => mode <= set_second;
                    when set_second => mode <= normal;
                end case;
            elsif mode = normal then
                if divider = SECOND_CLOCKS-1 then
                    divider <= 0;
                    seconds <= adjust(seconds, x"59", true);
                    if seconds = x"59" then
                        minutes <= adjust(minutes, x"59", true);
                        if minutes = x"59" then hours <= adjust(hours, x"23", true); end if;
                    end if;
                else
                    divider <= divider + 1;
                end if;
            elsif press(2) /= press(3) then
                case mode is
                    when set_hour => hours <= adjust(hours, x"23", press(2) = '1');
                    when set_minute => minutes <= adjust(minutes, x"59", press(2) = '1');
                    when set_second => seconds <= adjust(seconds, x"59", press(2) = '1');
                    when normal => null;
                end case;
            end if;
        end if;
    end process;

    with mode select mode_led_n <= "1110" when normal, "1101" when set_hour,
                                   "1011" when set_minute, "0111" when set_second;
    pm_led_n <= '0' when mode = normal and twelve_hour = '1' and hours >= x"12" else '1';
    process (mode, twelve_hour, hours, minutes, seconds)
        variable h : bcd_pair;
        variable f : display_frame;
    begin
        h := hours;
        if mode = normal and twelve_hour = '1' then
            if h = 0 then h := x"12";
            elsif h >= x"20" and h <= x"21" then h := h-unsigned'(x"18"); -- 20/21 -> 08/09
            elsif h > x"12" then h := h-unsigned'(x"12");
            end if;
        end if;
        f := (others => BLANK);
        if mode = normal or mode = set_hour then
            f(0) := FONT(to_integer(h(7 downto 4))); f(1) := FONT(to_integer(h(3 downto 0)));
        end if;
        if mode = normal or mode = set_minute then
            f(2) := FONT(to_integer(minutes(7 downto 4))); f(3) := FONT(to_integer(minutes(3 downto 0)));
        end if;
        if mode = normal or mode = set_second then
            f(4) := FONT(to_integer(seconds(7 downto 4))); f(5) := FONT(to_integer(seconds(3 downto 0)));
        end if;
        for pair in 0 to 2 loop f(2*pair+1) := f(2*pair+1) or DOT; end loop;
        frame <= f;
    end process;
end architecture;
