library ieee;
use ieee.std_logic_1164.all;

entity tb_breath_led is end entity;
architecture test of tb_breath_led is
	signal clk : std_logic := '0';
	signal done : boolean := false;
	signal keys : std_logic_vector(3 downto 0) := (others => '1');
	signal led_n : std_logic;
begin
	clk <= not clk after 5 ns when not done else '0';
	dut: entity work.breath_led(rtl)
		generic map (FAST_STEP_CLOCKS => 64, SAMPLE_CLOCKS => 1, STABLE_SAMPLES => 3)
		port map (clk, keys, led_n);

	process
		procedure tick(n : positive := 1) is
		begin
			for i in 1 to n loop wait until falling_edge(clk); end loop;
		end procedure;
		procedure reset_controls is
		begin
			keys <= "1101";  -- KEY2 low
			tick(12);
			assert led_n = '1' report "LED8 not off in reset" severity failure;
			keys <= "1111";
			tick(2);  -- synchronizer latency before the first active counting edge
		end procedure;
		procedure press(index : natural) is
		begin
			keys(index) <= '0';
			tick(6);  -- 2 synchronizer stages, 3 stable samples, consume press event
		end procedure;
		procedure lift(index : natural) is
		begin
			keys(index) <= '1';
			tick(8);
		end procedure;
		procedure expect_frame(expected_on : natural) is
			variable on_clocks : natural := 0;
		begin
			for i in 1 to 64 loop
				assert led_n = '1' or led_n = '0' report "unknown LED output" severity failure;
				if led_n = '0' then on_clocks := on_clocks + 1; end if;
				tick;
			end loop;
			assert on_clocks = expected_on report "PWM on clocks: expected " &
				integer'image(expected_on) & ", measured " & integer'image(on_clocks) severity failure;
		end procedure;
		procedure full_breath(speed_multiple : positive) is
			variable expected : natural;
		begin
			for step in 0 to 127 loop
				if step <= 64 then expected := step; else expected := 128-step; end if;
				for frame in 1 to speed_multiple loop
					expect_frame(expected);
				end loop;
			end loop;
		end procedure;
	begin
		reset_controls;
		full_breath(2);  -- default = 1 s
		for mode in 0 to 3 loop
			-- A short closure must not advance the speed. Hold the real press
			-- throughout a whole breath to catch auto-repeat while held.
			keys(0) <= '0'; tick(2); lift(0);
			press(0);
			case mode is
				when 0 => full_breath(3);
				when 1 => full_breath(4);
				when 2 => full_breath(1);
				when others => full_breath(2);
			end case;
			lift(0);
		end loop;

		reset_controls;
		tick(64*128-6);
		press(2);  -- freeze at full brightness
		lift(2);
		expect_frame(64);
		for level in 1 to 4 loop
			keys(3) <= '0'; tick(2); lift(3);
			press(3);
			-- The carrier keeps running while paused; a held KEY4 changes once.
			for i in 1 to 4 loop expect_frame(64-16*(level mod 4)); end loop;
			lift(3);
		end loop;
		press(2); lift(2); tick(128*16); -- resume on the descending ramp
		press(2); lift(2);
		expect_frame(48);

		-- Reset from a nondefault speed, brightness and pause setting.
		press(0); lift(0);
		press(3); lift(3);
		reset_controls;
		full_breath(2);
		report "PASS breath: four periods, PWM ramp, four peak levels, bounce, pause and reset"
			severity note;
		done <= true;
		wait;
	end process;
end architecture;
