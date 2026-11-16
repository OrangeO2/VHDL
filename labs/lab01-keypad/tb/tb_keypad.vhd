library ieee;
use ieee.std_logic_1164.all;

entity tb_keypad is end entity;
architecture test of tb_keypad is
	constant ROW_CYCLES : positive := 8;
	constant FRAME_TIME : time := 4*ROW_CYCLES*10 ns;
	signal clk : std_logic := '0';
	signal done : boolean := false;
	signal direct_n : std_logic_vector(3 downto 0) := (others => '1');
	signal switches : std_logic_vector(15 downto 0) := (others => '0');
	signal rows, release_rows, columns : std_logic_vector(3 downto 0);
	subtype digit is std_logic_vector(0 to 7);
	signal pl, pr, rl, rr : digit;
	signal enables : std_logic_vector(3 downto 0);
	type digits is array (0 to 10) of digit;
	constant GLYPHS : digits := (x"FC",x"60",x"DA",x"F2",x"66",x"B6",x"BE",
	                             x"E0",x"FE",x"F6",x"EE");
begin
	clk <= not clk after 5 ns when not done else '0';
	press_dut: entity work.keypad(rtl)
		generic map (ROW_CYCLES, 4, false)
		port map (clk, direct_n, columns, rows, pl, pr, enables(0), enables(1));
	release_dut: entity work.keypad(rtl)
		generic map (ROW_CYCLES, 4, true)
		port map (clk, direct_n, columns, release_rows, rl, rr, enables(2), enables(3));

	-- Model the board's column pull-ups and the four rows of switch contacts.
	process (rows, switches)
		variable sensed : std_logic_vector(3 downto 0);
	begin
		sensed := (others => '1');
		for r in 0 to 3 loop
			for c in 0 to 3 loop
				if rows(r) = '0' and switches(4*r+c) = '1' then
					sensed(c) := '0';
				end if;
			end loop;
		end loop;
		columns <= sensed;
	end process;
	process (clk)
		variable selected : natural;
	begin
		if rising_edge(clk) then
			selected := 0;
			for r in rows'range loop
				if rows(r) = '0' then selected := selected + 1;
				else assert rows(r) = 'Z' report "inactive row driven" severity failure;
				end if;
			end loop;
			assert selected = 1 and rows = release_rows report "invalid row scan" severity failure;
		end if;
	end process;

	process
		-- id 0 = blank; 1..16 = matrix; 17..20 = KEY1..4.
		procedure expect_digits(signal l, r : in digit; id : natural) is
			variable a, b : digit;
		begin
			if id = 0 then a := x"00"; b := x"00";
			elsif id <= 16 then a := GLYPHS(id/10); b := GLYPHS(id mod 10);
			else a := GLYPHS(10); b := GLYPHS(id-16);
			end if;
			assert l = a and r = b report "display mismatch for key " &
				integer'image(id) severity failure;
		end procedure;
		procedure expect_pair(press_id, release_id : natural) is
		begin
			expect_digits(pl, pr, press_id);
			expect_digits(rl, rr, release_id);
		end procedure;
		procedure contact(id : positive; closed : std_logic) is
		begin
			if id <= 16 then switches(id-1) <= closed;
			else direct_n(id-17) <= not closed;
			end if;
		end procedure;
	begin
		wait for FRAME_TIME;
		assert enables = "0000" report "digit enable polarity" severity failure;
		expect_pair(0, 0);
		for id in 1 to 20 loop
			-- Two frames of chatter must not qualify at the four-frame threshold.
			contact(id, '1'); wait for 2*FRAME_TIME;
			contact(id, '0'); wait for 5*FRAME_TIME;
			expect_pair(id-1, id-1);
			contact(id, '1'); wait for 6*FRAME_TIME;
			expect_pair(id, id-1);
			contact(id, '0'); wait for 2*FRAME_TIME;
			contact(id, '1'); wait for 6*FRAME_TIME;
			expect_pair(id, id-1);
			contact(id, '0'); wait for 6*FRAME_TIME;
			expect_pair(id, id);
		end loop;
		-- A held key cannot reclaim the display when a second key is released.
		contact(17, '1'); wait for 6*FRAME_TIME;
		contact(5, '1'); wait for 6*FRAME_TIME;
		contact(5, '0'); wait for 12*FRAME_TIME;
		expect_pair(5, 5);
		contact(17, '0'); wait for 6*FRAME_TIME;
		expect_pair(5, 17);
		report "PASS keypad: 20 keys, press/release, bounce, hold and scan" severity note;
		done <= true;
		wait;
	end process;
end architecture;
