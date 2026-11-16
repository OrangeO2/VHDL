library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.base_display.all;

entity thermometer is
    generic (CLOCKS_PER_US : positive := 12; CONVERSION_US : positive := 750_000;
             SLOT_CLOCKS : positive := 12_000; SAMPLE_CLOCKS : positive := 12_000;
             STABLE_SAMPLES : positive := 20);
    port (clk : in std_logic; key_n : in std_logic_vector(3 downto 0);
          dq : inout std_logic; mode_led_n : out std_logic_vector(2 downto 0);
          sck, rck, ser : out std_logic);
end entity;

architecture rtl of thermometer is
    type view_t is (live, maximum, minimum);
    signal view : view_t := live;
    signal fahrenheit, have_range : std_logic := '0';
    signal valid, new_sample, reset : std_logic;
    signal press : std_logic_vector(3 downto 0);
    signal raw, selected : signed(15 downto 0);
    signal high_raw, low_raw : signed(15 downto 0) := (others => '0');
    signal frame : display_frame;
begin
    keys: entity work.board_keys(rtl) generic map (SAMPLE_CLOCKS, STABLE_SAMPLES)
        port map (clk, key_n, reset, press);
    sensor: entity work.ds18b20_master(rtl) generic map (CLOCKS_PER_US, CONVERSION_US)
        port map (clk, reset, dq, raw, valid, new_sample);
    formatter: entity work.temperature_display(rtl) port map (clk, fahrenheit, valid, selected, frame);
    display: entity work.display_595(rtl) generic map (SLOT_CLOCKS)
        port map (clk, frame, sck, rck, ser);

    with view select selected <= raw when live, high_raw when maximum, low_raw when minimum;
    with view select mode_led_n <= "110" when live, "101" when maximum, "011" when minimum;
    process (clk)
    begin
        if rising_edge(clk) then
            if reset = '1' then
                view <= live; fahrenheit <= '0'; have_range <= '0';
            else
                if press(0) = '1' then fahrenheit <= not fahrenheit; end if;
                if press(2) = '1' then
                    case view is
                        when live => view <= maximum;
                        when maximum => view <= minimum;
                        when minimum => view <= live;
                    end case;
                end if;
                if new_sample = '1' or (press(3) = '1' and valid = '1') then
                    if have_range = '0' or press(3) = '1' or raw > high_raw then high_raw <= raw; end if;
                    if have_range = '0' or press(3) = '1' or raw < low_raw then low_raw <= raw; end if;
                    have_range <= '1';
                end if;
            end if;
        end if;
    end process;
end architecture;
