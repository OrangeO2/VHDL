library ieee;
use ieee.std_logic_1164.all;

-- Model the two cascaded chips at their pins. Publish one complete display scan.
entity hc595_monitor is
    port (sck, rck, ser : in std_logic; digits : out std_logic_vector(47 downto 0));
end entity;
architecture test of hc595_monitor is
begin
    process (sck, rck)
        variable shift : std_logic_vector(15 downto 0);
        variable frame : std_logic_vector(47 downto 0);
        variable index : natural range 0 to 5 := 0;
        variable clocks : natural := 0;
        variable select_n : std_logic_vector(7 downto 0);
    begin
        if rising_edge(sck) then
            shift := shift(14 downto 0) & ser;
            clocks := clocks+1;
        elsif rising_edge(rck) then
            select_n := (others => '1'); select_n(index) := '0';
            assert clocks = 16 and shift(7 downto 0) = select_n
                report "595 clock count, bit order or digit select is incorrect" severity failure;
            frame(47-index*8 downto 40-index*8) := shift(15 downto 8);
            clocks := 0;
            if index = 5 then digits <= frame; index := 0; else index := index+1; end if;
        end if;
    end process;
end architecture;
