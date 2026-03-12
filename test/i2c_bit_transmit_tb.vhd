library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;
use std.env.finish;
use work.i2c_defs.all;

entity i2c_bit_transmit_tb is
end entity i2c_bit_transmit_tb;

architecture sim of i2c_bit_transmit_tb is
  
  constant PERIOD: time := 20 us;  -- 50 KHz clock
  signal clk, rst, ready: std_logic;
  signal command: std_logic_vector(2 downto 0);
  signal scl, sda: std_logic;
  signal received_bit: std_logic;
  signal addr_r, data: std_logic_vector(7 downto 0);

begin

  dut_bit_transmit: entity work.i2c_bit_transmit
  generic map (
    -- Divided by 1000 wrt to actual frequencies for simulation speedup
    CLK_FREQ_HZ => 50_000, 
    I2C_FREQ_HZ => 100
  )
  port map (
    clk => clk,
    rst => rst,
    command => command,
    ready => ready,
    scl => scl,
    sda => sda,
    received_bit => received_bit
  );

  i2c_slave: entity work.i2c_slave_reg_8x8
  port map (
    clk => clk,
    rst => rst,
    scl => scl,
    sda => sda
  );

  clk_generator: process
  begin
    clk <= '0';
    wait for PERIOD/2;
    clk <= '1';
    wait for PERIOD/2;
  end process;

  -- Simulate the pull-up resistors
  sda <= 'H';
  scl <= 'H';

  stimuli: process
  begin
    rst <= '1';
    -- CMD_WAIT should be applied before releasing rst
    command <= CMD_WAIT;
    wait until rising_edge(clk);
    wait for PERIOD/4;
    rst <= '0';
    wait for 1 ms;
    addr_r <= x"22";
    data <= "11000011";
    -- Start condition
    command <= CMD_START;
    report "CMD_START";
    wait until rising_edge(ready);
    command <= CMD_WAIT;
    wait for PERIOD;
    -- Address
    for i in 7 downto 0 loop
      if addr_r(i) = '1' then
        command <= CMD_BIT1;
        report "CMD_BIT1";
      else
        command <= CMD_BIT0;
        report "CMD_BIT0";
      end if;
      wait until rising_edge(ready);
      command <= CMD_WAIT;
      wait for PERIOD;
    end loop;
    -- Read Acknowledge
    command <= CMD_RBIT;
    report "CMD_RBIT";
    wait until rising_edge(ready);
    report "ACK: " & std_logic'image(not received_bit);
    command <= CMD_WAIT;
    wait for PERIOD;
    -- Data
    for i in 7 downto 0 loop
      if data(i) = '1' then
        command <= CMD_BIT1;
        report "CMD_BIT1";
      else
        command <= CMD_BIT0;
        report "CMD_BIT0";
      end if;
      wait until rising_edge(ready);
      command <= CMD_WAIT;
      wait for PERIOD;
    end loop;
    -- Read Acknowledge
    command <= CMD_RBIT;
    report "CMD_RBIT";
    wait until rising_edge(ready);
    report "ACK: " & std_logic'image(not received_bit);
    command <= CMD_WAIT;
    wait for 1000*PERIOD;
    -- Repeated start
    command <= CMD_START;
    report "CMD_START";
    wait until rising_edge(ready);
    command <= CMD_WAIT;
    wait for PERIOD;
    -- Address 1010101 
    for i in 0 to 6 loop
      if (i mod 2) = 0 then
        command <= CMD_BIT1;
        report "CMD_BIT1";
      else
        command <= CMD_BIT0;
        report "CMD_BIT0";
      end if;
      wait until rising_edge(ready);
      command <= CMD_WAIT;
      wait for PERIOD;
    end loop;
    -- write operation
    command <= CMD_BIT0;
    report "CMD_BIT0";
    wait until rising_edge(ready);
    command <= CMD_WAIT;
    wait for PERIOD;
    -- Read Acknowledge
    command <= CMD_RBIT;
    report "CMD_RBIT";
    wait until rising_edge(ready);
    command <= CMD_WAIT;
    wait for PERIOD;
    -- Data 10101010
    for i in 0 to 7 loop
      if (i mod 2) = 0 then
        command <= CMD_BIT1;
        report "CMD_BIT1";
      else
        command <= CMD_BIT0;
        report "CMD_BIT0";
      end if;
      wait until rising_edge(ready);
      command <= CMD_WAIT;
      wait for PERIOD;
    end loop;
    -- Read Acknowledge
    command <= CMD_RBIT;
    report "CMD_RBIT";
    wait until rising_edge(ready);
    command <= CMD_WAIT;
    wait for PERIOD;
    -- Stop
    command <= CMD_STOP;
    report "CMD_STOP";
    wait for PERIOD;
    wait until rising_edge(ready);
    command <= CMD_WAIT;
    wait for 1000*PERIOD;
    finish;
  end process;
end architecture sim;
