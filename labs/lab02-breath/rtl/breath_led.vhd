library ieee;
use ieee.std_logic_1164.all;

entity breath_led is
	generic (
		-- A 0 -> 64 -> 0 triangle takes 128 steps. 128*46875 / 12 MHz = 0.5 s.
		FAST_STEP_CLOCKS : positive := 46875;
		SAMPLE_CLOCKS : positive := 12000;
		STABLE_SAMPLES : positive := 20
	);
	port (
		clk : in std_logic;
		key_n : in std_logic_vector(3 downto 0);  -- index 0 = KEY1
		led8_n : out std_logic
	);
end entity;

architecture rtl of breath_led is
	type tick_table is array (0 to 3) of positive;
	constant STEP_CLOCKS : tick_table := (FAST_STEP_CLOCKS, 2*FAST_STEP_CLOCKS,
	                                      3*FAST_STEP_CLOCKS, 4*FAST_STEP_CLOCKS);
	signal key_meta, key_sync : std_logic_vector(3 downto 0) := (others => '1');
	signal sample_count : natural range 0 to SAMPLE_CLOCKS-1 := 0;
	signal sample_en : std_logic;
	signal key_down, key_events : std_logic_vector(3 downto 0);
	signal speed : natural range 0 to 3 := 1;
	signal brightness : natural range 0 to 3 := 0;
	signal paused, falling : std_logic := '0';
	signal step_timer : natural range 0 to 4*FAST_STEP_CLOCKS-1 := 0;
	signal envelope : natural range 0 to 64 := 0;
	signal duty : natural range 0 to 64;
	signal carrier : natural range 0 to 63 := 0;
begin
	process (clk)
	begin
		if rising_edge(clk) then
			key_meta <= key_n;
			key_sync <= key_meta;
			if sample_count = SAMPLE_CLOCKS-1 then
				sample_count <= 0;
			else
				sample_count <= sample_count + 1;
			end if;
		end if;
	end process;
	sample_en <= '1' when sample_count = SAMPLE_CLOCKS-1 else '0';
	key_down <= not key_sync;
	keys: entity work.key_debounce(rtl)
		generic map (WIDTH => 4, N => STABLE_SAMPLES)
		port map (clk, sample_en, key_down, key_events, open);

	process (clk)
	begin
		if rising_edge(clk) then
			if key_sync(1) = '0' then             -- KEY2: hold in reset
				speed <= 1;
				brightness <= 0;
				paused <= '0';
				carrier <= 0;
				envelope <= 0;
				falling <= '0';
				step_timer <= 0;
			else
				carrier <= (carrier + 1) mod 64;
				if key_events(3) = '1' then       -- KEY4: peak brightness
					brightness <= (brightness + 1) mod 4;
				end if;
				if key_events(2) = '1' then       -- KEY3: freeze/resume envelope
					paused <= not paused;
				end if;
				if key_events(0) = '1' then       -- KEY1: restart at new speed
					speed <= (speed + 1) mod 4;
					carrier <= 0;
					envelope <= 0;
					falling <= '0';
					step_timer <= 0;
				elsif paused = '0' then
					if step_timer = STEP_CLOCKS(speed)-1 then
						step_timer <= 0;
						if falling = '0' then
							envelope <= envelope + 1;
							if envelope = 63 then falling <= '1'; end if;
						else
							envelope <= envelope - 1;
							if envelope = 1 then falling <= '0'; end if;
						end if;
					else
						step_timer <= step_timer + 1;
					end if;
				end if;
			end if;
		end if;
	end process;
	-- Peak on-time in each 64-clock PWM frame: 64, 48, 32, 16 clocks.
	with brightness select duty <=
		envelope                     when 0,
		envelope - envelope/4        when 1,
		envelope/2                   when 2,
		envelope/4                   when others;
	led8_n <= '0' when carrier < duty else '1';
end architecture;
