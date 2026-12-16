library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;


entity fsm_game is
    generic(
        SYS_CLK_FREQ : integer := 100_000_000;    -- 100 MHz zedboard
        GAME_TIME    : integer := 120             -- seconds per lv
    );
    port(
        clk          : in  std_logic;
        rst          : in  std_logic;

        btn_reset_raw      : in  std_logic;
        btn_start_raw      : in  std_logic;
        btn_home_raw       : in  std_logic;
        btn_colorblind_raw : in  std_logic;
        btn_physics_raw    : in  std_logic;

        mpu_scl      : inout std_logic;
        mpu_sda      : inout std_logic;

        hdmi_clk   : out std_logic;
        hdmi_de     : out std_logic;
        hdmi_hsync     : out std_logic;
        hdmi_vsync     : out std_logic;
        hdmi_data      : out std_logic_vector(15 downto 0);
        hdmi_scl     : inout std_logic;
        hdmi_sda     : inout std_logic;
        hdmi_hpd     : in  std_logic;

        dbg_state    : out std_logic_vector(1 downto 0);
        dbg_timer    : out integer range 0 to 999;
        dbg_winner   : out std_logic
    );
end entity;

architecture rtl of fsm_game is

    constant GS_IDLE    : std_logic_vector(1 downto 0) := "00";
    constant GS_LEVEL   : std_logic_vector(1 downto 0) := "01";
    constant GS_PLAYING : std_logic_vector(1 downto 0) := "10";
    constant GS_RESULT  : std_logic_vector(1 downto 0) := "11";

    signal state : std_logic_vector(1 downto 0) := GS_IDLE;

    signal btn_reset,      btn_reset_p      : std_logic;
    signal btn_start,      btn_start_p      : std_logic;
    signal btn_home,       btn_home_p       : std_logic;
    signal btn_colorblind, btn_colorblind_p : std_logic;
    signal btn_physics,    btn_physics_p    : std_logic;

    signal level_select : std_logic_vector(1 downto 0) := "00";
    signal physics_mode : std_logic_vector(1 downto 0) := "00";
    signal colorblind   : std_logic := '0';
    signal timer_secs   : integer range 0 to 999 := GAME_TIME;
    signal ball_enable  : std_logic := '0';
    signal ball_reset   : std_logic := '0';
    signal level_won    : std_logic;
    signal winner       : std_logic := '0';

    constant ONE_SEC_CNT : integer := SYS_CLK_FREQ;
    signal sec_cnt : integer range 0 to ONE_SEC_CNT-1 := 0;

    signal mpu_start_read : std_logic := '0';
    signal mpu_busy       : std_logic;
    signal mpu_error      : std_logic;
    signal mpu_sensor_fault : std_logic;

    signal acc_x_s  : signed(15 downto 0);
    signal acc_y_s  : signed(15 downto 0);
    signal acc_z_s  : signed(15 downto 0);
    signal gyro_x_s : signed(15 downto 0);
    signal gyro_y_s : signed(15 downto 0);
    signal gyro_z_s : signed(15 downto 0);
    signal temp_s   : signed(15 downto 0);

    constant MPU_READ_INTERVAL : integer := SYS_CLK_FREQ / 50;
    signal mpu_cnt : integer range 0 to MPU_READ_INTERVAL := 0;

    signal rst_ff   : std_logic_vector(1 downto 0) := (others => '0');
    signal rst_sync : std_logic := '0';

begin

    process(clk)
    begin
        if rising_edge(clk) then
            rst_ff   <= rst_ff(0) & rst;
            rst_sync <= rst_ff(1);
        end if;
    end process;

    u_deb_reset : entity work.Debounce
        port map(
            clk => clk, rst => rst_sync,
            btn_in => btn_reset_raw,
            btn_out => btn_reset, btn_pressed => btn_reset_p,
            btn_released => open
        );

    u_deb_start : entity work.Debounce
        port map(
            clk => clk, rst => rst_sync,
            btn_in => btn_start_raw,
            btn_out => btn_start, btn_pressed => btn_start_p,
            btn_released => open
        );

    u_deb_home : entity work.Debounce
        port map(
            clk => clk, rst => rst_sync,
            btn_in => btn_home_raw,
            btn_out => btn_home, btn_pressed => btn_home_p,
            btn_released => open
        );

    u_deb_colorblind : entity work.Debounce
        port map(
            clk => clk, rst => rst_sync,
            btn_in => btn_colorblind_raw,
            btn_out => btn_colorblind, btn_pressed => btn_colorblind_p,
            btn_released => open
        );

    u_deb_physics : entity work.Debounce
        port map(
            clk => clk, rst => rst_sync,
            btn_in => btn_physics_raw,
            btn_out => btn_physics, btn_pressed => btn_physics_p,
            btn_released => open
        );

        
    u_mpu : entity work.mpu6050_driver
        port map(
            clk        => clk,
            rst        => rst_sync,
            start_read => mpu_start_read,
            scl        => mpu_scl,
            sda        => mpu_sda,
            gyro_x     => gyro_x_s,
            gyro_y     => gyro_y_s,
            gyro_z     => gyro_z_s,
            acc_x      => acc_x_s,
            acc_y      => acc_y_s,
            acc_z      => acc_z_s,
            temp       => temp_s,
            busy       => mpu_busy,
            error_flag => mpu_error,
            sensor_fault => mpu_sensor_fault
        );

    -- MPU readings every ~50 Hz
    process(clk, rst_sync)
    begin
        if rst_sync = '1' then
            mpu_cnt        <= 0;
            mpu_start_read <= '0';
        elsif rising_edge(clk) then
            mpu_start_read <= '0';
            if mpu_busy = '0' then
                if mpu_cnt < MPU_READ_INTERVAL then
                    mpu_cnt <= mpu_cnt + 1;
                else
                    mpu_start_read <= '1';
                    mpu_cnt        <= 0;
                end if;
            end if;
        end if;
    end process;
    
    process(clk, rst_sync)
    begin
        if rst_sync = '1' then
            sec_cnt    <= 0;
            timer_secs <= GAME_TIME;
        elsif rising_edge(clk) then
            if state = GS_PLAYING and mpu_sensor_fault = '0' then
                if sec_cnt = ONE_SEC_CNT - 1 then
                    sec_cnt <= 0;
                    if timer_secs > 0 then
                        timer_secs <= timer_secs - 1;
                    end if;
                else
                    sec_cnt <= sec_cnt + 1;
                end if;
            else
                sec_cnt <= 0;
            end if;
        end if;
    end process;

    
    process(clk, rst_sync)
    begin
        if rst_sync = '1' then
            state        <= GS_IDLE;
            level_select <= "00";
            physics_mode <= "00";
            colorblind   <= '0';
            timer_secs   <= GAME_TIME;
            ball_enable  <= '0';
            ball_reset   <= '0';
            winner       <= '0';
        elsif rising_edge(clk) then

            ball_reset <= '0';

            if btn_colorblind_p = '1' then
                colorblind <= not colorblind;
            end if;

            if btn_home_p = '1' then
                state <= GS_IDLE;
                ball_enable <= '0';
            end if;

            case state is

                when GS_IDLE =>
                    ball_enable <= '0';
                    if btn_start_p = '1' and mpu_sensor_fault = '0' then
                        state        <= GS_LEVEL;
                        level_select <= "00";
                    end if;


                when GS_LEVEL =>
                    ball_enable <= '0';

                    if btn_physics_p = '1' then
                        case level_select is
                            when "00"   => level_select <= "01";
                            when "01"   => level_select <= "10";
                            when others => level_select <= "00";
                        end case;
                    end if;

                    if btn_start_p = '1' and mpu_sensor_fault = '0' then
                        state       <= GS_PLAYING;
                        timer_secs  <= GAME_TIME;
                        ball_reset  <= '1';
                        ball_enable <= '1';
                        winner      <= '0';
                    end if;

                    
                when GS_PLAYING =>
                    ball_enable <= '1';

                    if btn_physics_p = '1' then
                        case physics_mode is
                            when "00"   => physics_mode <= "01";
                            when "01"   => physics_mode <= "10";
                            when others => physics_mode <= "00";
                        end case;
                    end if;

                    if btn_reset_p = '1' then
                        timer_secs <= GAME_TIME;
                        ball_reset <= '1';
                    end if;

                    if level_won = '1' then
                        winner      <= '1';
                        state       <= GS_RESULT;
                        ball_enable <= '0';

                    elsif timer_secs = 0 then
                        winner      <= '0';
                        state       <= GS_RESULT;
                        ball_enable <= '0';
                    end if;

                    
                when GS_RESULT =>
                    ball_enable <= '0';

                    if btn_start_p = '1' then
                        state <= GS_IDLE;
                    end if;

                when others =>
                    state <= GS_IDLE;
            end case;
        end if;
    end process;

    
    u_maze : entity work.create_maze
        generic map(
            SYS_CLK_FREQ => SYS_CLK_FREQ,
            TILT_THRESH  => 4000
        )
        port map(
            clk          => clk,
            rst          => rst_sync,
            
            game_state   => state,
            level_select => level_select,
            physics_mode => physics_mode,
            colorblind   => colorblind,
            ball_enable  => ball_enable,
            ball_reset   => ball_reset,
            
            acc_x        => acc_x_s,
            acc_y        => acc_y_s,
            
            timer_secs   => timer_secs,
            
            winner       => winner,
            level_won    => level_won,
            
            hdmi_clk   => hdmi_clk,
            hdmi_de     => hdmi_de,
            hdmi_hsync     => hdmi_hsync,
            hdmi_vsync     => hdmi_vsync,
            hdmi_data      => hdmi_data,
            hdmi_scl     => hdmi_scl,
            hdmi_sda     => hdmi_sda,
            hdmi_hpd     => hdmi_hpd,
            sensor_fault => mpu_sensor_fault
        );

    dbg_state  <= state;
    dbg_timer  <= timer_secs;
    dbg_winner <= winner;

end architecture;
