-- i2c_slave_reg_8x8 - i2c slave register file
-- Intended to test the implementation of an i2c master
-- 8x8-bit register file accessible through i2c interface
-- Follows writing and reading sequences (see section 3) as described in
-- the Application Report "Understanding the I2C Bus" by Texas Instruments 
-- https://www.ti.com/lit/an/slva704/slva704.pdf

-- Based on:
-- https://github.com/alinja/iic_slave/blob/6d9561c648db7c2e517f5a09a60dd329517b2142/iic_slave_mm_8x8.vhd

-- iic_slave_mm_8x8 - i2c slave to memory mapped 8-bit addr/8bit bus master
--
-- Fully sycnchronous RTL VHL implementation of I2C/SMBus/TWI/two-wire bus slave.
-- Focus on usability, readability and clock frequency instead of absolutely
-- minimum resource usage (about 130 LE/LUT4/FF).
--
-- Memory-mapped interface to 8-bit addr, 8-bit data Avalon/AXI style bus 
-- with handshake, stretching scl when needed.
--
-- Supports standard mode/fast mode/fast mode plus. 25MHz works as minimum clk 
-- frequency for 400kHz bus, but 200 MHz should be reachable on many FPGAs.
--
-- Adjustable PHY glitch filter. Longer filters tolerate more noise, but require higher
-- clock frequency. In my setup with 10k pullups and 30cm wires, 27M requires len=2 (bus 600k),
-- 125M requires len=3 (bus 1600k).
--
-- Test bench with I2C master simulation model is included. Syntesizable projects 
-- for Vivado an Quartus free versions are included. Tested on hardware using the
-- included Arduino project for Trinket M0
--
-- This code is released to public domain, but I appreciate feedback and improvements. 
--

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

package i2c_slave_reg_8x8_pkg is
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
end package;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

use work.i2c_slave_phy_pkg.all;

entity i2c_slave_reg_8x8 is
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
end entity i2c_slave_reg_8x8;

architecture test of i2c_slave_reg_8x8 is

  type reg_file_t is array (0 to 7) of std_logic_vector(7 downto 0);
  impure function init_reg_file_hex return reg_file_t is
    file text_file: text open read_mode is "../src/slave/register_file_content_hex.txt";
    variable text_line: line;
    variable reg_file_content: reg_file_t;
  begin
    for i in reg_file_t'range loop
      readline(text_file, text_line);
      hread(text_line, reg_file_content(i));
    end loop;
    return reg_file_content;
  end function;

	signal start : std_logic;
	signal wdata_valid : std_logic;
	signal wdata_ack, wdata_ack_nxt   : std_logic;
	signal wdata_nxt, wdata       : std_logic_vector(7 downto 0);
	signal rdata_rd_mode : std_logic;
	signal rdata_nxt, rdata         : std_logic_vector(7 downto 0);
	signal rdata_done    : std_logic;
	signal rdata_ack     : std_logic;
	signal stretch_clk   : std_logic;
	signal stop : std_logic;

	type protocol_fsm_t is ( idle, dev_addr, reg_addr, write_data, read_data);	
	signal protocol_fsm_nxt, protocol_fsm : protocol_fsm_t;
  signal reg_file: reg_file_t := init_reg_file_hex;
  signal reg_sel_nxt, reg_sel: integer range 0 to 7;

begin

	phy: i2c_slave_phy generic map (
		FILTER_LEN => FILTER_LEN
	) port map (
		clk => clk,
		rst => rst,
		scl => scl,
		sda => sda,
		start       => start,
		wdata_valid => wdata_valid,
		wdata_ack   => wdata_ack,
		wdata       => wdata,
		rdata_rd_mode => rdata_rd_mode,
		rdata       => rdata,
		rdata_done  => rdata_done,
		rdata_ack   => rdata_ack,
		stretch_clk => stretch_clk,
		stop        => stop
	);

  registers: process(clk)
  begin
    if rising_edge(clk) then
      if rst then
        protocol_fsm <= idle;
        reg_sel <= 0;
        wdata_ack <= '0';
        rdata <= (others => '0');
      else
        protocol_fsm <= protocol_fsm_nxt;
        reg_sel <= reg_sel_nxt;
        wdata_ack <= wdata_ack_nxt;
        rdata <= rdata_nxt;
      end if;
    end if;
  end process;

  fsm_next_state_logic: process(all)
    variable HANDLE_START_STOP : std_logic;
  begin
    HANDLE_START_STOP := '0';
    stretch_clk <= '0';

    wdata_nxt <= wdata;
    rdata_nxt <= rdata;
    case protocol_fsm is
      when idle =>
        wdata_ack_nxt <= '0';
        if start = '1' then
          protocol_fsm_nxt <= dev_addr;
        end if;
      when dev_addr =>
        if wdata_valid = '1' then
          if wdata(7 downto 1) = ADDRESS(7 downto 1) then
            wdata_ack_nxt <= '1';
            if wdata(0) = '1' then
              protocol_fsm_nxt <= read_data;
            else
              protocol_fsm_nxt <= reg_addr;
            end if;
          else
            protocol_fsm_nxt <= idle;
          end if;
        else
          HANDLE_START_STOP := '1';
        end if;
      when reg_addr =>
        if wdata_valid = '1' then
          wdata_ack_nxt <= '1';
          reg_sel_nxt <= to_integer(unsigned(wdata(2 downto 0)));
          protocol_fsm_nxt <= write_data;
        else
					HANDLE_START_STOP := '1';
        end if;
      when write_data =>
        if wdata_valid = '1' then
          reg_file(reg_sel) <= wdata;
          -- Increment register selection
          if reg_sel = 7 then
            reg_sel_nxt <= 0;
          else
            reg_sel_nxt <= reg_sel + 1;
          end if;
          protocol_fsm_nxt <= write_data;
        else
          HANDLE_START_STOP := '1';
        end if;
      when others => -- read_data
        rdata_nxt <= reg_file(reg_sel);
        HANDLE_START_STOP := '1';
        if rdata_done = '1' then
          if rdata_ack = '0' then
            rdata_nxt <= x"ff";
            protocol_fsm_nxt <= idle;
          else
            if reg_sel = 7 then
              reg_sel_nxt <= 0;
            else
              reg_sel_nxt <= reg_sel + 1;
            end if;
          end if;
        end if;
    end case;
    if HANDLE_START_STOP = '1' then
      if stop = '1' then
        protocol_fsm_nxt <= idle;
      end if;
      if start = '1' then
        protocol_fsm_nxt <= dev_addr;
      end if;
    end if;
  end process;

  rdata_rd_mode <= '1' when protocol_fsm = read_data else '0';

end architecture;
