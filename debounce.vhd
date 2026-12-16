library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

--============================================================================
-- COUNTER_SIZE = 19 and clk = 100 MHz (zedboard):
--   debounce time = 2^20 / 100e6 ≈ 10.49 ms
--============================================================================
entity Debounce is
    generic(
        COUNTER_SIZE : integer := 19
    );
    port(
        clk          : in  std_logic;   -- 100 MHz zedboard
        rst          : in  std_logic;
        btn_in       : in  std_logic;
        btn_out      : out std_logic;
        btn_pressed  : out std_logic;
        btn_released : out std_logic
    );
end entity Debounce;

architecture Behavioral of Debounce is

    signal sync_ff      : std_logic_vector(1 downto 0) := (others => '0');

    signal counter      : unsigned(COUNTER_SIZE downto 0) := (others => '0');

    signal btn_stable   : std_logic := '0';
    signal btn_stable_d : std_logic := '0';

begin

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                sync_ff      <= (others => '0');
                counter      <= (others => '0');
                btn_stable   <= '0';
                btn_stable_d <= '0';
                btn_out      <= '0';
                btn_pressed  <= '0';
                btn_released <= '0';
            else
                sync_ff(0) <= btn_in;
                sync_ff(1) <= sync_ff(0);

                if sync_ff(1) /= btn_stable then
                    counter <= (others => '0');
                elsif counter(COUNTER_SIZE) = '0' then
                    counter <= counter + 1;
                end if;

                if counter(COUNTER_SIZE) = '1' then
                    btn_stable <= sync_ff(1);
                end if;
                
                btn_stable_d <= btn_stable;

                btn_out      <= btn_stable;
                btn_pressed  <= btn_stable and not btn_stable_d;  -- fronte di salita
                btn_released <= (not btn_stable) and btn_stable_d; -- fronte di discesa
            end if;
        end if;
    end process;

end architecture Behavioral;
