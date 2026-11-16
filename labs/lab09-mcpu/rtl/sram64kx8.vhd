library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.mcpu_programs.all;

-- The reference CPU ties the upper ten SRAM address bits to zero.
entity sram64kx8 is
    generic (IMAGE : ram_image := BOARD_IMAGE);
    port (
        clk, reset_n : in std_logic;
        addr         : in unsigned(5 downto 0);
        we_n         : in std_logic;
        write_data   : in byte_t;
        read_data    : out byte_t;
        ready        : out std_logic
    );
end entity;

architecture rtl of sram64kx8 is
    signal ram : ram_image;
    signal boot_addr : unsigned(5 downto 0) := (others => '0');
    signal loaded : std_logic := '0';
    signal wr_addr : unsigned(5 downto 0);
    signal wr_data : byte_t;
begin
    read_data <= ram(to_integer(addr));
    ready <= loaded;
    wr_addr <= boot_addr when loaded = '0' else addr;
    wr_data <= IMAGE(to_integer(boot_addr)) when loaded = '0' else write_data;
    process (clk)
    begin
        if rising_edge(clk) then
            if reset_n = '1' and (loaded = '0' or we_n = '0') then
                ram(to_integer(wr_addr)) <= wr_data;
            end if;
            if reset_n = '0' then
                boot_addr <= (others => '0');
                loaded <= '0';
            elsif loaded = '0' then
                if boot_addr = 63 then
                    loaded <= '1';
                else
                    boot_addr <= boot_addr + 1;
                end if;
            end if;
        end if;
    end process;
end architecture;
