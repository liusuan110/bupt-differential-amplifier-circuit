library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity PWM_SIM_ALL is
    port(
        clk            : in  std_logic;                      -- 1 MHz clock
        rst            : in  std_logic;                      -- active-high reset

        btn_inc        : in  std_logic;                      -- short/long press button

        key_code_vec   : in  std_logic_vector(3 downto 0);   -- 4x4 keypad decoded value
        key_pulse      : in  std_logic;                      -- one pulse for one key press

        pwm_out        : out std_logic;                      -- PWM output

        duty_value_vec : out std_logic_vector(7 downto 0);   -- confirmed duty value
        disp_value_vec : out std_logic_vector(7 downto 0)    -- current display / pre-decoded data
    );
end PWM_SIM_ALL;

architecture Behavioral of PWM_SIM_ALL is

    signal duty_reg      : integer range 1 to 100 := 1;

    signal input_value   : integer range 0 to 999 := 0;
    signal digit_count   : integer range 0 to 3 := 0;
    signal input_active  : std_logic := '0';

    signal ms_div        : integer range 0 to 999 := 0;
    signal tick_1ms      : std_logic := '0';

    signal press_ms      : integer range 0 to 3000 := 0;
    signal repeat_ms     : integer range 0 to 200 := 0;

    signal btn_d         : std_logic := '0';
    signal key_pulse_d   : std_logic := '0';

    signal pwm_cnt       : integer range 0 to 9999 := 0;

begin

    ------------------------------------------------------------
    -- output current duty and display value
    ------------------------------------------------------------
    duty_value_vec <= std_logic_vector(to_unsigned(duty_reg, 8));

    process(duty_reg, input_value, input_active)
        variable disp_int : integer range 0 to 100;
    begin
        if input_active = '1' then
            if input_value > 100 then
                disp_int := 100;
            else
                disp_int := input_value;
            end if;
        else
            disp_int := duty_reg;
        end if;

        disp_value_vec <= std_logic_vector(to_unsigned(disp_int, 8));
    end process;

    ------------------------------------------------------------
    -- main control: button + keypad + PWM
    ------------------------------------------------------------
    process(clk, rst)
        variable key_code_int : integer range 0 to 15;
        variable key_rise     : std_logic;
        variable btn_release  : std_logic;
        variable next_input   : integer range 0 to 999;
        variable high_count   : integer range 0 to 10000;
    begin
        if rst = '1' then

            duty_reg      <= 1;

            input_value   <= 0;
            digit_count   <= 0;
            input_active  <= '0';

            ms_div        <= 0;
            tick_1ms      <= '0';

            press_ms      <= 0;
            repeat_ms     <= 0;

            btn_d         <= '0';
            key_pulse_d   <= '0';

            pwm_cnt       <= 0;
            pwm_out       <= '0';

        elsif rising_edge(clk) then

            ----------------------------------------------------
            -- basic edge detection
            ----------------------------------------------------
            key_code_int := to_integer(unsigned(key_code_vec));
            key_rise    := key_pulse and (not key_pulse_d);
            btn_release := btn_d and (not btn_inc);

            key_pulse_d <= key_pulse;
            btn_d       <= btn_inc;

            ----------------------------------------------------
            -- 1 ms tick from 1 MHz clock
            ----------------------------------------------------
            tick_1ms <= '0';

            if ms_div = 999 then
                ms_div   <= 0;
                tick_1ms <= '1';
            else
                ms_div <= ms_div + 1;
            end if;

            ----------------------------------------------------
            -- keypad input
            -- 0~9: number
            -- 10 : *
            -- 15 : #
            ----------------------------------------------------
            if key_rise = '1' then

                if key_code_int >= 0 and key_code_int <= 9 then

                    if digit_count = 0 then
                        input_value  <= key_code_int;
                        digit_count  <= 1;
                        input_active <= '1';

                    elsif digit_count < 3 then
                        next_input := input_value * 10 + key_code_int;

                        if next_input > 999 then
                            input_value <= 999;
                        else
                            input_value <= next_input;
                        end if;

                        digit_count  <= digit_count + 1;
                        input_active <= '1';
                    end if;

                elsif key_code_int = 10 then
                    -- * clear current input
                    input_value  <= 0;
                    digit_count  <= 0;
                    input_active <= '0';

                elsif key_code_int = 15 then
                    -- # confirm
                    if digit_count > 0 then
                        if input_value < 1 then
                            duty_reg <= 1;
                        elsif input_value > 100 then
                            duty_reg <= 100;
                        else
                            duty_reg <= input_value;
                        end if;
                    end if;

                    input_value  <= 0;
                    digit_count  <= 0;
                    input_active <= '0';
                end if;
            end if;

            ----------------------------------------------------
            -- button short press / long press
            ----------------------------------------------------
            if tick_1ms = '1' then

                if btn_inc = '1' then

                    if press_ms < 3000 then
                        press_ms <= press_ms + 1;
                    end if;

                    -- long press starts after 0.5 s
                    if press_ms = 499 then
                        if duty_reg = 100 then
                            duty_reg <= 1;
                        else
                            duty_reg <= duty_reg + 1;
                        end if;

                        repeat_ms <= 0;

                        input_value  <= 0;
                        digit_count  <= 0;
                        input_active <= '0';

                    elsif press_ms > 499 then
                        -- after long press starts, every 0.1 s +1
                        if repeat_ms = 99 then
                            repeat_ms <= 0;

                            if duty_reg = 100 then
                                duty_reg <= 1;
                            else
                                duty_reg <= duty_reg + 1;
                            end if;

                            input_value  <= 0;
                            digit_count  <= 0;
                            input_active <= '0';

                        else
                            repeat_ms <= repeat_ms + 1;
                        end if;
                    end if;

                else
                    repeat_ms <= 0;
                end if;

                -- short press: release before 0.5 s
                if btn_release = '1' then
                    if press_ms >= 20 and press_ms < 500 then
                        if duty_reg = 100 then
                            duty_reg <= 1;
                        else
                            duty_reg <= duty_reg + 1;
                        end if;

                        input_value  <= 0;
                        digit_count  <= 0;
                        input_active <= '0';
                    end if;

                    press_ms  <= 0;
                    repeat_ms <= 0;
                end if;
            end if;

            ----------------------------------------------------
            -- PWM generator
            -- 1 MHz clock, 10000 counts = 10 ms
            ----------------------------------------------------
            if pwm_cnt = 9999 then
                pwm_cnt <= 0;
            else
                pwm_cnt <= pwm_cnt + 1;
            end if;

            high_count := duty_reg * 100;

            if pwm_cnt < high_count then
                pwm_out <= '1';
            else
                pwm_out <= '0';
            end if;

        end if;
    end process;

end Behavioral;