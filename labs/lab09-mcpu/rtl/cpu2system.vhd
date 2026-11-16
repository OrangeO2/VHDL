library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.mcpu_programs.all;

-- Based on the course CPU8BIT2 (tb02cpu2.vhd), after Tim Boescke's MCPU.
-- PC, carry and opcode semantics are retained. On-chip RAM uses separate
-- read/write paths and samples a store on the system clock's rising edge.
entity cpu2system is
    generic (IMAGE : ram_image := BOARD_IMAGE);
    port (
        clk, reset_n : in std_logic;
        akku_o       : out std_logic_vector(8 downto 0);
        addr_o       : out unsigned(5 downto 0);
        oe_n, we_n   : out std_logic
    );
end entity;

architecture rtl of cpu2system is
    type state_t is (fetch, exec_nor, exec_add, store, clear_carry);
    signal state : state_t := fetch;
    signal adreg, pc : unsigned(5 downto 0) := (others => '0');
    signal akku : unsigned(8 downto 0) := (others => '0');
    signal mem_data : byte_t;
    signal ready, running, store_n : std_logic;
begin
    memory: entity work.sram64kx8(rtl)
        generic map (IMAGE => IMAGE)
        port map (clk, reset_n, adreg, store_n, std_logic_vector(akku(7 downto 0)),
                  mem_data, ready);
    running <= ready and reset_n;
    store_n <= '0' when running = '1' and state = store else '1';
    oe_n <= '0' when running = '1' and
                 (state = fetch or state = exec_add or state = exec_nor) else '1';
    we_n <= store_n;
    akku_o <= std_logic_vector(akku);
    addr_o <= adreg;

    process (clk)
    begin
        if rising_edge(clk) then
            if running = '0' then
                state <= fetch;
                adreg <= (others => '0');
                pc <= (others => '0');
                akku <= (others => '0');
            elsif state = fetch then
                pc <= adreg + 1;
                adreg <= unsigned(mem_data(5 downto 0));
                case mem_data(7 downto 6) is
                    when "00" => state <= exec_nor;
                    when "01" => state <= exec_add;
                    when "10" => state <= store;
                    when others =>
                        -- With C=0 the operand address is the next fetch.
                        if akku(8) = '1' then state <= clear_carry; end if;
                end case;
            else
                adreg <= pc;
                state <= fetch;
                case state is
                    when exec_nor =>
                        akku(7 downto 0) <= akku(7 downto 0) nor unsigned(mem_data);
                    when exec_add =>
                        akku <= ('0' & akku(7 downto 0)) + ('0' & unsigned(mem_data));
                    when clear_carry => akku(8) <= '0';
                    when others => null; -- STA is committed by the RAM on this edge
                end case;
            end if;
        end if;
    end process;
end architecture;
