library ieee;
use ieee.std_logic_1164.all;

entity keypad is
	generic (
		ROW_CLOCKS : positive := 3000;       -- 250 us per row at 12 MHz
		STABLE_FRAMES : positive := 40;      -- one sample per 1 ms frame
		UPDATE_ON_RELEASE : boolean := false
	);
	port (
		clk : in std_logic;
		key_n, col_n : in std_logic_vector(3 downto 0);
		row_n : out std_logic_vector(3 downto 0);
		seg_l, seg_r : out std_logic_vector(0 to 7); -- a b c d e f g dp
		dig_l_n, dig_r_n : out std_logic
	);
end entity;

architecture rtl of keypad is
	subtype segments is std_logic_vector(0 to 7);
	type font_table is array (0 to 10) of segments;
	-- Common cathode; segment '1' lights it. Entry 10 is the letter A.
	constant FONT : font_table := (
		"11111100", "01100000", "11011010", "11110010", "01100110",
		"10110110", "10111110", "11100000", "11111110", "11110110", "11101110"
	);
	type key_label is record
		left_digit, right_digit : natural range 0 to 10;
	end record;
	type label_table is array (0 to 19) of key_label;
	-- Each contact selects two fixed glyphs: matrix 01..16, then KEY1..4 = A1..A4.
	constant LABELS : label_table := (
		(0,1),(0,2),(0,3),(0,4),(0,5),(0,6),(0,7),(0,8),(0,9),
		(1,0),(1,1),(1,2),(1,3),(1,4),(1,5),(1,6),
		(10,1),(10,2),(10,3),(10,4)
	);
	signal active_key : natural range 0 to 20 := 0;  -- zero selects the blank power-up display
	signal key_meta, key_sync, col_meta, col_sync : std_logic_vector(3 downto 0)
		:= (others => '1');
	signal row : natural range 0 to 3 := 0;
	signal divider : natural range 0 to ROW_CLOCKS-1 := 0;
	signal frame : std_logic_vector(19 downto 0) := (others => '0');
	signal frame_ready : std_logic := '0';
	signal down_event, up_event, event_bits : std_logic_vector(19 downto 0);
begin
	rows: for i in 0 to 3 generate
		row_n(i) <= '0' when row = i else 'Z';
	end generate;
	process (clk)
	begin
		if rising_edge(clk) then
			key_meta <= key_n;
			key_sync <= key_meta;
			col_meta <= col_n;
			col_sync <= col_meta;
			frame_ready <= '0';
			if divider = ROW_CLOCKS-1 then
				divider <= 0;
				frame(4*row+3 downto 4*row) <= not col_sync;
				if row = 3 then
					row <= 0;
					frame(19 downto 16) <= not key_sync;
					frame_ready <= '1';
				else
					row <= row + 1;
				end if;
			else
				divider <= divider + 1;
			end if;
		end if;
	end process;

	filter_keys: entity work.key_debounce(rtl)
		generic map (WIDTH => 20, N => STABLE_FRAMES)
		port map (clk, frame_ready, frame, down_event, up_event);
	event_bits <= up_event when UPDATE_ON_RELEASE else down_event;

	process (clk)
	begin
		if rising_edge(clk) then
			-- The lowest index wins if several events arrive on the same frame.
			for i in 0 to 19 loop
				if event_bits(i) = '1' then
					active_key <= i + 1;
					exit;
				end if;
			end loop;
		end if;
	end process;
	process (active_key)
	begin
		seg_l <= (others => '0');
		seg_r <= (others => '0');
		for i in LABELS'range loop
			if active_key = i + 1 then
				seg_l <= FONT(LABELS(i).left_digit);
				seg_r <= FONT(LABELS(i).right_digit);
			end if;
		end loop;
	end process;
	dig_l_n <= '0';
	dig_r_n <= '0';
end architecture;
