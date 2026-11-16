library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity ds18b20_master is
    generic (CLOCKS_PER_US : positive := 12; CONVERSION_US : positive := 750_000);
    port (clk, reset : in std_logic; dq : inout std_logic;
          raw : out signed(15 downto 0); valid, new_sample : out std_logic);
end entity;

architecture rtl of ds18b20_master is
    type state_t is (reset_low, presence, transmit, converting, receive_bits, retry);
    type transaction_t is (configure, convert, read_pad);
    signal state : state_t := reset_low;
    signal transaction : transaction_t := configure;
    signal divider : natural range 0 to CLOCKS_PER_US-1 := 0;
    signal us : natural range 0 to 750_000 := 0;
    signal byte_no : natural range 0 to 4 := 0;
    signal bit_no : natural range 0 to 71 := 0;
    signal tx : std_logic_vector(7 downto 0);
    signal dq_meta, dq_sync, present : std_logic := '1';
    signal scratch_raw : signed(15 downto 0) := (others => '0');
    signal crc : std_logic_vector(7 downto 0) := (others => '0');
begin
    assert CONVERSION_US <= 750_000 report "Conversion delay exceeds timer" severity failure;
    process (byte_no, transaction)
    begin
        case byte_no is
            when 0 => tx <= x"CC";  -- Skip ROM, one sensor on the board
            when 1 =>
                case transaction is
                    when configure => tx <= x"4E";
                    when convert   => tx <= x"44";
                    when read_pad  => tx <= x"BE";
                end case;
            when 2 => tx <= x"4B"; -- volatile TH and TL, no EEPROM write
            when 3 => tx <= x"46";
            when others => tx <= x"7F"; -- 12-bit resolution
        end case;
    end process;

    dq <= '0' when reset = '0' and
             (state = reset_low or (state = receive_bits and us < 3) or
             (state = transmit and (us < 6 or (tx(bit_no mod 8) = '0' and us < 62))))
          else 'Z';
    process (clk)
        variable shifted_crc : std_logic_vector(7 downto 0);
    begin
        if rising_edge(clk) then
            dq_meta <= to_x01(dq);
            dq_sync <= dq_meta;
            new_sample <= '0';
            if reset = '1' then
                divider <= 0; us <= 0; state <= reset_low; transaction <= configure;
                valid <= '0'; raw <= (others => '0');
            elsif divider = CLOCKS_PER_US-1 then
                divider <= 0;
                us <= us+1;
                case state is
                    when reset_low =>
                        if us = 499 then
                            us <= 0; present <= '0'; state <= presence;
                        end if;
                    when presence =>
                        if us = 69 then present <= not dq_sync; end if;
                        if us = 499 then
                            us <= 0;
                            if present = '1' and dq_sync = '1' then
                                state <= transmit; byte_no <= 0; bit_no <= 0;
                            else
                                state <= retry; valid <= '0';
                            end if;
                        end if;
                    when transmit =>
                        if us = 69 then
                            us <= 0;
                            if bit_no = 7 then
                                bit_no <= 0;
                                if transaction = configure and byte_no = 4 then
                                    transaction <= convert; state <= reset_low;
                                elsif transaction = convert and byte_no = 1 then
                                    state <= converting;
                                elsif transaction = read_pad and byte_no = 1 then
                                    state <= receive_bits; crc <= (others => '0');
                                else
                                    byte_no <= byte_no+1;
                                end if;
                            else
                                bit_no <= bit_no+1;
                            end if;
                        end if;
                    when converting =>
                        if us = CONVERSION_US-1 then
                            transaction <= read_pad; state <= reset_low; us <= 0;
                        end if;
                    when receive_bits =>
                        if us = 13 then
                            if bit_no < 16 then scratch_raw(bit_no) <= dq_sync; end if;
                            shifted_crc := '0' & crc(7 downto 1);
                            if (crc(0) xor dq_sync) = '1' then shifted_crc := shifted_crc xor x"8C"; end if;
                            crc <= shifted_crc;
                        end if;
                        if us = 69 then
                            us <= 0;
                            if bit_no = 71 then
                                if crc = x"00" and scratch_raw >= -880 and scratch_raw <= 2000 then
                                    raw <= scratch_raw; valid <= '1'; new_sample <= '1';
                                    transaction <= convert; state <= reset_low;
                                else
                                    valid <= '0'; state <= retry;
                                end if;
                            else
                                bit_no <= bit_no+1;
                            end if;
                        end if;
                    when retry =>
                        if us = 99_999 then
                            state <= reset_low; transaction <= configure; us <= 0;
                        end if;
                end case;
            else
                divider <= divider+1;
            end if;
        end if;
    end process;
end architecture;
