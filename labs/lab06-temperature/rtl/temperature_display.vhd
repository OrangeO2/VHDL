library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.base_display.all;

entity temperature_display is
    port (clk, fahrenheit, valid : in std_logic; raw : in signed(15 downto 0);
          frame : out display_frame);
end entity;

architecture rtl of temperature_display is
    signal step : natural range 0 to 15 := 0;
    signal magnitude : unsigned(14 downto 0) := (others => '0');
    signal bcd : unsigned(19 downto 0) := (others => '0');
    signal negative, show_f, available : boolean := false;
begin
    process (clk)
        variable quarter_cents : integer range -100_000 to 110_000;
        variable reading : integer range -880 to 2000;
        variable decimal_value : unsigned(19 downto 0);
        variable f : display_frame;
    begin
        if rising_edge(clk) then
            if step = 0 then
                -- Units of 1/400 degree keep Fahrenheit exact until final rounding.
                reading := 0;
                if valid = '1' then reading := to_integer(raw); end if;
                if fahrenheit = '1' then quarter_cents := reading*45 + 12_800;
                else quarter_cents := reading*25;
                end if;
                magnitude <= to_unsigned((abs(quarter_cents)+2)/4, magnitude'length);
                negative <= quarter_cents < 0;
                show_f <= fahrenheit = '1'; available <= valid = '1';
                bcd <= (others => '0'); step <= 1;
            else
                -- Shift one binary bit into the five BCD digits per clock.
                decimal_value := bcd;
                for i in 0 to 4 loop
                    if bcd(4*i+3 downto 4*i) >= 5 then
                        decimal_value(4*i+3 downto 4*i) := bcd(4*i+3 downto 4*i)+3;
                    end if;
                end loop;
                decimal_value := decimal_value(18 downto 0) & magnitude(14);
                bcd <= decimal_value;
                magnitude <= magnitude(13 downto 0) & '0';
                if step = 15 then
                    step <= 0;
                    f := (others => DASH);
                    if available then
                        for i in 0 to 4 loop
                            f(4-i) := FONT(to_integer(decimal_value(4*i+3 downto 4*i)));
                        end loop;
                        if decimal_value(19 downto 16) = 0 then
                            f(0) := BLANK;
                            if decimal_value(15 downto 12) = 0 then
                                f(1) := BLANK;
                                if negative then f(1) := DASH; end if;
                            elsif negative then f(0) := DASH;
                            end if;
                        end if;
                        f(2) := f(2) or DOT;
                    end if;
                    if show_f then f(5) := x"71"; else f(5) := x"39"; end if;
                    frame <= f;
                else
                    step <= step+1;
                end if;
            end if;
        end if;
    end process;
end architecture;
