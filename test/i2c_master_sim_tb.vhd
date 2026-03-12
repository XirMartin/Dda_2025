-- example tesbench

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.finish;

use work.i2c_master_sim_pkg.all;
use work.i2c_defs.all;

entity i2c_master_sim_tb is
end entity i2c_master_sim_tb;

architecture test of i2c_master_sim_tb is

  component i2c_bit_transmit is
    generic (
      CLK_FREQ_HZ: integer := 50_000_000;  -- Clock frequency in Hz
      I2C_FREQ_HZ: integer := 100_000       -- I2C clock frequency in Hz
    );
    port (
      clk, rst: in std_logic;
      command: in std_logic_vector(2 downto 0);
      ready: out std_logic;
      scl: inout std_logic;
      sda: inout std_logic;
      received_bit: out std_logic
    );
  end component;

  component i2c_slave_reg_8x8 is
    generic(
      ADDRESS : std_logic_vector(7 downto 0) := x"20"; -- device address in 8-bit format, bit0 ignored
      FILTER_LEN : integer range 0 to 8 := 3
    ); 
    port(
      clk : in std_logic;
      rst : in std_logic;

      -- IO pins
      scl : inout std_logic;
      sda : inout std_logic
    );
    end component;
	constant CLK_PERIOD : time := 20.0 ns;
	
	signal clk : std_logic := '0';
	signal rst : std_logic := '1';

	signal scl : std_logic;
	signal sda : std_logic;
	-- signal rdata_rd_mode : std_logic := '0';
  signal command: std_logic_vector(2 downto 0);
  signal ready, received_bit: std_logic;
	
begin

	dut_i2c_slave: i2c_slave_reg_8x8 
  port map (
		clk => clk,
		rst => rst,
		scl => scl,
		sda => sda
  );

  dut_bit_transmit: i2c_bit_transmit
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


	clk <= not clk after CLK_PERIOD /2;
	rst <= '0' after 2 us;
	-- rdata_rd_mode <= '1' after 97.15 us, '0' after 140 us;

	scl <= 'H';
	sda <= 'H';

  -- time_based_finish: process
  -- begin
  --   wait for 500 ms;
  --   finish;
  -- end process;
  

	stimuli: process
		variable ACK : std_logic;
		variable BYTE : std_logic_vector(7 downto 0);
		variable BYTE1 : std_logic_vector(7 downto 0);
		variable BYTE2 : std_logic_vector(7 downto 0);
		variable BYTE3 : std_logic_vector(7 downto 0);
	begin

		i2c_init(command);
		wait until rst = '0';
		
    wait for 10 us;
		-- raw multibyte write access
    -- Doesn't match address, should be ignored
		i2c_start(command, ready);
		i2c_sendbyte(command, ready, received_bit, x"22", ACK); 
		assert ACK = '0' report "Unexpected ACK: " & std_logic'image(ACK) severity failure;
		i2c_sendbyte(command, ready, received_bit, x"00", ACK);
		assert ACK = '0' report "Unexpected ACK: " & std_logic'image(ACK) severity failure;
		i2c_sendbyte(command, ready, received_bit, x"08", ACK);
		assert ACK = '0' report "Unexpected ACK: " & std_logic'image(ACK) severity failure;
    i2c_stop(command, ready);
    wait for 10 us;
    -- raw multibyte write acess
    -- Matches device address, should be acknowledged
		i2c_start(command, ready);
		i2c_sendbyte(command, ready, received_bit, x"20", ACK); 
		assert ACK = '1' report "Unexpected ACK: " & std_logic'image(ACK) severity failure;
		i2c_sendbyte(command, ready, received_bit, x"03", ACK);
		assert ACK = '1' report "Unexpected ACK: " & std_logic'image(ACK) severity failure;
		i2c_sendbyte(command, ready, received_bit, x"01", ACK); -- reg 3
		assert ACK = '1' report "Unexpected ACK: " & std_logic'image(ACK) severity failure;
		i2c_sendbyte(command, ready, received_bit, x"02", ACK); -- reg 4
		assert ACK = '1' report "Unexpected ACK: " & std_logic'image(ACK) severity failure;
		i2c_sendbyte(command, ready, received_bit, x"03", ACK); -- reg 5
		assert ACK = '1' report "Unexpected ACK: " & std_logic'image(ACK) severity failure;
		i2c_sendbyte(command, ready, received_bit, x"04", ACK); -- reg6
		assert ACK = '1' report "Unexpected ACK: " & std_logic'image(ACK) severity failure;
		i2c_sendbyte(command, ready, received_bit, x"05", ACK); -- reg7
		assert ACK = '1' report "Unexpected ACK: " & std_logic'image(ACK) severity failure;
		i2c_sendbyte(command, ready, received_bit, x"06", ACK); -- reg0
		assert ACK = '1' report "Unexpected ACK: " & std_logic'image(ACK) severity failure;
		i2c_stop(command, ready);
		wait for 30 us;
		
		-- raw multibyte read access
		i2c_start(command, ready);
		i2c_sendbyte(command, ready, received_bit, x"20", ACK);
		assert ACK = '1' report "Unexpected ACK: " & std_logic'image(ACK) severity failure;
		i2c_sendbyte(command, ready, received_bit, x"00", ACK);
		assert ACK = '1' report "Unexpected ACK: " & std_logic'image(ACK) severity failure;
		wait for 5 us;
		i2c_start(command, ready);
		i2c_sendbyte(command, ready, received_bit, x"21", ACK);
		assert ACK = '1' report "Unexpected ACK: " & std_logic'image(ACK) severity failure;
		i2c_receivebyte(command, ready,  received_bit,BYTE, '1');
		assert BYTE = x"06" report "Unexpected BYTE: " & to_hex_string(BYTE) severity failure;
		i2c_receivebyte(command, ready,  received_bit,BYTE, '1');
		assert BYTE = x"00" report "Unexpected BYTE: " & to_hex_string(BYTE) severity failure;
		i2c_receivebyte(command, ready,  received_bit,BYTE, '1');
		assert BYTE = x"00" report "Unexpected BYTE: " & to_hex_string(BYTE) severity failure;
		i2c_receivebyte(command, ready,  received_bit,BYTE, '1');
		assert BYTE = x"01" report "Unexpected BYTE: " & to_hex_string(BYTE) severity failure;
		i2c_receivebyte(command, ready,  received_bit,BYTE, '0');
		assert BYTE = x"02" report "Unexpected BYTE: " & to_hex_string(BYTE) severity failure;
		i2c_stop(command, sda);
		wait for 30 us;

		-- raw mismatched multibyte read access
		i2c_start(command, ready);
		i2c_sendbyte(command, ready, received_bit, x"ab", ACK);
		assert ACK = '0' report "Unexpected ACK: " & std_logic'image(ACK) severity failure;
		i2c_sendbyte(command, ready, received_bit, x"ba", ACK);
		assert ACK = '0' report "Unexpected ACK: " & std_logic'image(ACK) severity failure;
		i2c_start(command, ready);
		i2c_sendbyte(command, ready, received_bit, x"ab", ACK);
		assert ACK = '0' report "Unexpected ACK: " & std_logic'image(ACK) severity failure;
		i2c_receivebyte(command, ready,  received_bit,BYTE, '1');
		assert BYTE = x"ff" report "Unexpected BYTE" severity failure;
		i2c_receivebyte(command, ready,  received_bit,BYTE, '0');
		assert BYTE = x"ff" report "Unexpected BYTE" severity failure;
		i2c_stop(command, sda);
		wait for 30 us;

		--- test recovery from various incorrect accesses
		i2c_start(command, ready);
		i2c_sendbyte(command, ready, received_bit, x"c2", ACK);
		i2c_stop(command, sda);
		wait for 30 us;
		i2c_start(command, ready);
		i2c_sendbyte(command, ready, received_bit, x"c2", ACK);
		i2c_sendbyte(command, ready, received_bit, x"00", ACK);
		i2c_stop(command, sda);
		wait for 30 us;
		i2c_start(command, ready);
		i2c_sendbyte(command, ready, received_bit, x"c2", ACK);
		i2c_sendbyte(command, ready, received_bit, x"00", ACK);
		i2c_start(command, ready);
		i2c_sendbyte(command, ready, received_bit, x"c2", ACK);
		i2c_stop(command, sda);
		wait for 30 us;

		-- simple 8-bit register accesses with higher level interfaces
		i2c_reg8_write(command, ready, received_bit, x"82", x"00", x"ff");
		wait for 30 us;
		i2c_reg8_write(command, ready, received_bit, x"20", x"03", x"ff");
		i2c_reg8_write(command, ready, received_bit, x"20", x"02", x"00");
		i2c_reg8_write(command, ready, received_bit, x"20", x"ff", x"81");
		wait for 30 us;
		i2c_reg8_read(command, ready, received_bit, x"20", x"03", BYTE);
		assert BYTE = x"ff" report "Unexpected BYTE" severity failure;
		i2c_reg8_read(command, ready, received_bit, x"20", x"02", BYTE);
		assert BYTE = x"00" report "Unexpected BYTE" severity failure;
		i2c_reg8_read(command, ready, received_bit, x"20", x"ff", BYTE);
		wait for 30 us;

		i2c_reg8_write(command, ready, received_bit, x"20", x"02", 2, x"7e", x"81");
		i2c_reg8_read(command, ready, received_bit, x"20", x"02", BYTE);
		assert BYTE = x"7e" report "Unexpected BYTE" severity failure;
		i2c_reg8_read(command, ready, received_bit, x"20", x"03", BYTE);
		assert BYTE = x"81" report "Unexpected BYTE" severity failure;
		wait for 30 us;

		i2c_reg8_write(command, ready, received_bit, x"20", x"00", 4, x"7f", x"01", x"33", x"66");
		i2c_reg8_read(command, ready, received_bit, x"20", x"00", BYTE);
		assert BYTE = x"7f" report "Unexpected BYTE" severity failure;
		i2c_reg8_read(command, ready, received_bit, x"20", x"01", BYTE);
		assert BYTE = x"01" report "Unexpected BYTE" severity failure;
		i2c_reg8_read(command, ready, received_bit, x"20", x"02", BYTE);
		assert BYTE = x"33" report "Unexpected BYTE" severity failure;
		i2c_reg8_read(command, ready, received_bit, x"20", x"03", BYTE);
		assert BYTE = x"66" report "Unexpected BYTE" severity failure;
		wait for 30 us;

		i2c_reg8_write(command, ready, received_bit, x"20", x"00", 4, x"cc", x"aa", x"55", x"f1");
		i2c_reg8_read(command, ready, received_bit, x"20", x"00", 4, BYTE, BYTE1, BYTE2, BYTE3);
		assert BYTE  = x"cc" report "Unexpected BYTE" severity failure;
		assert BYTE1 = x"aa" report "Unexpected BYTE" severity failure;
		assert BYTE2 = x"55" report "Unexpected BYTE" severity failure;
		assert BYTE3 = x"f1" report "Unexpected BYTE" severity failure;
		wait for 30 us;
	
    finish;
	end process;
	
end;
