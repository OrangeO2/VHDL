library ieee;
use ieee.std_logic_1164.all;

entity mcpu_board is
    port (
        clk, key2_n : in std_logic;
        led_n       : out std_logic_vector(7 downto 0) -- bit 0 = LED1
    );
end entity;

architecture rtl of mcpu_board is
    signal reset_meta, reset_n : std_logic := '0';
    signal akku : std_logic_vector(8 downto 0);
begin
    process (clk)
    begin
        if rising_edge(clk) then
            reset_meta <= key2_n;
            reset_n <= reset_meta;
        end if;
    end process;
    cpu: entity work.cpu2system(rtl)
        port map (clk, reset_n, akku, open, open, open);
    led_n <= not akku(7 downto 0);
end architecture;
