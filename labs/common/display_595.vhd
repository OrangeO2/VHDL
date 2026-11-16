library ieee;
use ieee.std_logic_1164.all;

package base_display is
    subtype segments is std_logic_vector(7 downto 0); -- DP,g,f,e,d,c,b,a
    type display_frame is array (0 to 5) of segments; -- left to right
    type digit_font is array (0 to 9) of segments;
    constant FONT : digit_font := (x"3F", x"06", x"5B", x"4F", x"66",
                                  x"6D", x"7D", x"07", x"7F", x"6F");
    constant BLANK : segments := x"00";
    constant DASH  : segments := x"40";
    constant DOT   : segments := x"80";
end package;

library ieee;
use ieee.std_logic_1164.all;
use work.base_display.all;

entity display_595 is
    generic (SLOT_CLOCKS : positive := 12_000); -- one digit per millisecond
    port (clk : in std_logic; frame : in display_frame; sck, rck, ser : out std_logic);
end entity;

architecture rtl of display_595 is
    signal digit : natural range 0 to 5 := 0;
    signal count : natural range 0 to SLOT_CLOCKS-1 := 0;
    signal serial_word : std_logic_vector(15 downto 0) := (others => '1');
    signal snapshot : display_frame := (others => BLANK);
begin
    assert SLOT_CLOCKS >= 36 report "A slot must fit one 16-bit transfer" severity failure;
    ser <= serial_word(15);
    process (clk)
        variable cathodes : std_logic_vector(7 downto 0);
    begin
        if rising_edge(clk) then
            sck <= '0';
            rck <= '0';
            if count = 0 then
                cathodes := (others => '1');
                cathodes(digit) := '0';
                if digit = 0 then
                    snapshot <= frame;
                    serial_word <= frame(0) & cathodes;
                else
                    serial_word <= snapshot(digit) & cathodes;
                end if;
            elsif count <= 32 then
                if count mod 2 = 1 then
                    sck <= '1';
                else
                    serial_word <= serial_word(14 downto 0) & '0';
                end if;
            elsif count = 33 then
                rck <= '1'; -- transfer both chips' new outputs simultaneously
            end if;
            if count = SLOT_CLOCKS-1 then
                count <= 0;
                if digit = 5 then digit <= 0; else digit <= digit+1; end if;
            else
                count <= count+1;
            end if;
        end if;
    end process;
end architecture;
