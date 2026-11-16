library ieee;
use ieee.std_logic_1164.all;

entity board_keys is
    generic (SAMPLE_CLOCKS : positive := 12_000; STABLE_SAMPLES : positive := 20);
    port (clk : in std_logic; key_n : in std_logic_vector(3 downto 0);
          reset : out std_logic; press : out std_logic_vector(3 downto 0));
end entity;

architecture rtl of board_keys is
    signal meta, down : std_logic_vector(3 downto 0) := (others => '0');
    signal divider : natural range 0 to SAMPLE_CLOCKS-1 := 0;
    signal sample_en : std_logic;
begin
    process (clk)
    begin
        if rising_edge(clk) then
            meta <= not key_n;
            down <= meta;
            if divider = SAMPLE_CLOCKS-1 then divider <= 0; else divider <= divider+1; end if;
        end if;
    end process;
    reset <= down(1);
    sample_en <= '1' when divider = SAMPLE_CLOCKS-1 else '0';
    keys: entity work.key_debounce(rtl)
        generic map (4, STABLE_SAMPLES)
        port map (clk, sample_en, down, press, open);
end architecture;
