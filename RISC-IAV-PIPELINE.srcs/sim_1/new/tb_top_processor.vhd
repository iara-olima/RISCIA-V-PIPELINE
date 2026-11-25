library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_top_processor is
end tb_top_processor;

architecture Behavior of tb_top_processor is

    component top_processor
        Port (
            clk   : in  STD_LOGIC;
            rst   : in  STD_LOGIC;
            Start : in  STD_LOGIC
        );
    end component;

    signal clk   : STD_LOGIC := '0';
    signal rst   : STD_LOGIC := '0';
    signal Start : STD_LOGIC := '0';

    constant clk_period : time := 10 ns;

begin

    uut: top_processor port map (
        clk   => clk,
        rst   => rst,
        Start => Start
    );

    clk_process: process
    begin
        clk <= '0';
        wait for clk_period/2;
        clk <= '1';
        wait for clk_period/2;
    end process;

    stim_proc: process
    begin
        rst <= '1';
        Start <= '0';
        wait for 20 ns;
        
        -- 2. Reset
        rst <= '0';
        wait for 10 ns;
        
        Start <= '1';
        wait for 10 ns;
        Start <= '0';

        wait for 500 ns;

        wait;
    end process;

end Behavior;