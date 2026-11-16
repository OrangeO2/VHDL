library ieee;
use ieee.std_logic_1164.all;

-- Input bits are already synchronous; a '1' denotes a pressed key.
-- Accept a transition only after N consecutive samples disagree with held.
entity key_debounce is
	generic (WIDTH : positive; N : positive);
	port (
		clk, sample_en : in std_logic;
		sample_down    : in std_logic_vector(WIDTH-1 downto 0);
		pressed, released : out std_logic_vector(WIDTH-1 downto 0)
	);
end entity;

architecture rtl of key_debounce is
	type count_array is array (0 to WIDTH-1) of natural range 0 to N-1;
	signal count : count_array := (others => 0);
	signal held  : std_logic_vector(WIDTH-1 downto 0) := (others => '0');
begin
	process (clk)
	begin
		if rising_edge(clk) then
			pressed  <= (others => '0');
			released <= (others => '0');
			if sample_en = '1' then
				for i in held'range loop
					if sample_down(i) = held(i) then
						count(i) <= 0;
					elsif count(i) = N-1 then
						held(i) <= sample_down(i);
						pressed(i) <= sample_down(i);
						released(i) <= not sample_down(i);
						count(i) <= 0;
					else
						count(i) <= count(i) + 1;
					end if;
				end loop;
			end if;
		end if;
	end process;
end architecture;
