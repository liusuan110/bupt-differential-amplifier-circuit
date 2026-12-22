library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity led_breathing is
    Port (
        clk : in  STD_LOGIC;                         -- 实验板 1MHz 时钟
        key : in  STD_LOGIC;                         -- 按键，按下为高电平
        led : out STD_LOGIC_VECTOR(15 downto 0)      -- LD15~LD0，高电平点亮
    );
end led_breathing;

architecture Behavioral of led_breathing is

    subtype LED_VECTOR is STD_LOGIC_VECTOR(15 downto 0);

    constant CLK_FREQ_HZ        : integer := 1000000;
    constant STEP_CYCLES        : integer := CLK_FREQ_HZ / 4;      -- 0.25s
    constant DEBOUNCE_CYCLES    : integer := CLK_FREQ_HZ / 50;     -- 20ms
    constant PWM_PERIOD         : integer := 1000;                 -- PWM 周期，1MHz/1000=1kHz
    constant BREATH_MAX_LEVEL   : integer := PWM_PERIOD;
    constant BREATH_STEP_CYCLES : integer := CLK_FREQ_HZ / 500;    -- 2ms 调一次亮度，1000级=2s

    -- 异步呼吸灯完整周期：0 -> 1000 -> 0，共 2000 个亮度步进，周期约 4s
    constant ASYNC_PHASE_MAX    : integer := BREATH_MAX_LEVEL * 2;

    signal mode_sel  : integer range 0 to 3 := 0;  -- 0走马灯，1幕布，2同步呼吸，3异步呼吸
    signal mode_last : integer range 0 to 3 := 0;

    signal key_meta      : STD_LOGIC := '0';
    signal key_sync      : STD_LOGIC := '0';
    signal key_candidate : STD_LOGIC := '0';
    signal key_stable    : STD_LOGIC := '0';
    signal key_prev      : STD_LOGIC := '0';
    signal debounce_cnt  : integer range 0 to DEBOUNCE_CYCLES := 0;

    signal step_cnt : integer range 0 to STEP_CYCLES - 1 := 0;

    signal walk_pos : integer range 0 to 15 := 15;
    signal walk_dir : integer range 0 to 1 := 0; -- 0: LD15 -> LD0，1: LD0 -> LD15

    signal curtain_phase : integer range 0 to 15 := 0;

    signal pwm_cnt       : integer range 0 to PWM_PERIOD - 1 := 0;
    signal breath_cnt    : integer range 0 to BREATH_STEP_CYCLES - 1 := 0;
    signal breath_level  : integer range 0 to BREATH_MAX_LEVEL := 0;
    signal breath_dir    : integer range 0 to 1 := 1; -- 1变亮，0变暗
    signal async_phase   : integer range 0 to ASYNC_PHASE_MAX - 1 := 0;

    signal led_reg : STD_LOGIC_VECTOR(15 downto 0) := (others => '0');

    function one_hot(pos : integer) return LED_VECTOR is
        variable result : LED_VECTOR;
    begin
        result := (others => '0');
        result(pos) := '1';
        return result;
    end function;

    function curtain_value(phase : integer) return LED_VECTOR is
        variable result : LED_VECTOR;
        variable left_limit  : integer range 0 to 15;
        variable right_limit : integer range 0 to 15;
    begin
        result := (others => '0');

        if phase <= 7 then
            left_limit := 7 - phase;
            right_limit := 8 + phase;
        else
            left_limit := phase - 7;
            right_limit := 22 - phase;
        end if;

        for i in 0 to 15 loop
            if i >= left_limit and i <= right_limit then
                result(i) := '1';
            end if;
        end loop;

        return result;
    end function;

    -- 三角波亮度函数
    -- phase=0 最暗，phase=1000 最亮，phase=1999 接近最暗
    function triangle_level(phase : integer; offset : integer) return integer is
        variable p : integer range 0 to ASYNC_PHASE_MAX - 1;
        variable v : integer range 0 to BREATH_MAX_LEVEL;
    begin
        p := (phase + offset) mod ASYNC_PHASE_MAX;

        if p <= BREATH_MAX_LEVEL then
            v := p;
        else
            v := ASYNC_PHASE_MAX - p;
        end if;

        return v;
    end function;

begin

    ----------------------------------------------------
    -- 按键同步、防抖、模式切换
    -- 每按一次：0 -> 1 -> 2 -> 3 -> 0
    ----------------------------------------------------
    process(clk)
    begin
        if rising_edge(clk) then

            key_meta <= key;
            key_sync <= key_meta;

            if key_sync /= key_candidate then
                key_candidate <= key_sync;
                debounce_cnt <= 0;
            elsif debounce_cnt < DEBOUNCE_CYCLES then
                debounce_cnt <= debounce_cnt + 1;
            else
                key_stable <= key_candidate;
            end if;

            key_prev <= key_stable;

            if key_stable = '1' and key_prev = '0' then
                if mode_sel = 3 then
                    mode_sel <= 0;
                else
                    mode_sel <= mode_sel + 1;
                end if;
            end if;

        end if;
    end process;

    ----------------------------------------------------
    -- 主控制进程
    ----------------------------------------------------
    process(clk)
        variable temp_led     : STD_LOGIC_VECTOR(15 downto 0);
        variable red_level    : integer range 0 to BREATH_MAX_LEVEL;
        variable yellow_level : integer range 0 to BREATH_MAX_LEVEL;
        variable green_level  : integer range 0 to BREATH_MAX_LEVEL;
        variable blue_level   : integer range 0 to BREATH_MAX_LEVEL;
    begin
        if rising_edge(clk) then

            -- 切换模式时初始化状态
            if mode_sel /= mode_last then
                mode_last <= mode_sel;
                step_cnt <= 0;
                walk_pos <= 15;
                walk_dir <= 0;
                curtain_phase <= 0;
                pwm_cnt <= 0;
                breath_cnt <= 0;
                breath_level <= 0;
                breath_dir <= 1;
                async_phase <= 0;
                led_reg <= (others => '0');

            else
                case mode_sel is

                    ------------------------------------------------
                    -- 模式0：走马灯
                    -- LD15 -> LD0 -> LD15，每步0.25s
                    ------------------------------------------------
                    when 0 =>
                        led_reg <= one_hot(walk_pos);

                        if step_cnt = STEP_CYCLES - 1 then
                            step_cnt <= 0;

                            if walk_dir = 0 then
                                if walk_pos = 0 then
                                    walk_dir <= 1;
                                    walk_pos <= 1;
                                else
                                    walk_pos <= walk_pos - 1;
                                end if;
                            else
                                if walk_pos = 15 then
                                    walk_dir <= 0;
                                    walk_pos <= 14;
                                else
                                    walk_pos <= walk_pos + 1;
                                end if;
                            end if;

                        else
                            step_cnt <= step_cnt + 1;
                        end if;

                    ------------------------------------------------
                    -- 模式1：幕布模式
                    -- 从 LD7、LD8 向两边依次点亮，
                    -- 再从两边向中间依次熄灭
                    ------------------------------------------------
                    when 1 =>
                        led_reg <= curtain_value(curtain_phase);

                        if step_cnt = STEP_CYCLES - 1 then
                            step_cnt <= 0;

                            if curtain_phase = 15 then
                                curtain_phase <= 0;
                            else
                                curtain_phase <= curtain_phase + 1;
                            end if;

                        else
                            step_cnt <= step_cnt + 1;
                        end if;

                    ------------------------------------------------
                    -- 模式2：同步呼吸灯
                    -- 16个LED同步呼吸，2s变亮，2s变暗
                    ------------------------------------------------
                    when 2 =>
                        if pwm_cnt = PWM_PERIOD - 1 then
                            pwm_cnt <= 0;
                        else
                            pwm_cnt <= pwm_cnt + 1;
                        end if;

                        if pwm_cnt < breath_level then
                            led_reg <= (others => '1');
                        else
                            led_reg <= (others => '0');
                        end if;

                        if breath_cnt = BREATH_STEP_CYCLES - 1 then
                            breath_cnt <= 0;

                            if breath_dir = 1 then
                                if breath_level = BREATH_MAX_LEVEL then
                                    breath_dir <= 0;
                                    breath_level <= BREATH_MAX_LEVEL - 1;
                                else
                                    breath_level <= breath_level + 1;
                                end if;
                            else
                                if breath_level = 0 then
                                    breath_dir <= 1;
                                    breath_level <= 1;
                                else
                                    breath_level <= breath_level - 1;
                                end if;
                            end if;

                        else
                            breath_cnt <= breath_cnt + 1;
                        end if;

                    ------------------------------------------------
                    -- 模式3：异步呼吸灯，选做功能
                    --
                    -- 默认颜色分组：
                    -- 红：LD15~LD12
                    -- 黄：LD11~LD8
                    -- 绿：LD7~LD4
                    -- 蓝：LD3~LD0
                    --
                    -- 初始亮度：红 < 黄 < 绿 < 蓝
                    -- 四组LED相位错开，实现异步呼吸
                    ------------------------------------------------
                    when others =>
                        if pwm_cnt = PWM_PERIOD - 1 then
                            pwm_cnt <= 0;
                        else
                            pwm_cnt <= pwm_cnt + 1;
                        end if;

                        red_level    := triangle_level(async_phase, 0);
                        yellow_level := triangle_level(async_phase, BREATH_MAX_LEVEL / 4);
                        green_level  := triangle_level(async_phase, BREATH_MAX_LEVEL / 2);
                        blue_level   := triangle_level(async_phase, BREATH_MAX_LEVEL * 3 / 4);

                        temp_led := (others => '0');

                        if pwm_cnt < red_level then
                            temp_led(15 downto 12) := (others => '1');
                        end if;

                        if pwm_cnt < yellow_level then
                            temp_led(11 downto 8) := (others => '1');
                        end if;

                        if pwm_cnt < green_level then
                            temp_led(7 downto 4) := (others => '1');
                        end if;

                        if pwm_cnt < blue_level then
                            temp_led(3 downto 0) := (others => '1');
                        end if;

                        led_reg <= temp_led;

                        if breath_cnt = BREATH_STEP_CYCLES - 1 then
                            breath_cnt <= 0;

                            if async_phase = ASYNC_PHASE_MAX - 1 then
                                async_phase <= 0;
                            else
                                async_phase <= async_phase + 1;
                            end if;

                        else
                            breath_cnt <= breath_cnt + 1;
                        end if;

                end case;
            end if;

        end if;
    end process;

    led <= led_reg;

end Behavioral;