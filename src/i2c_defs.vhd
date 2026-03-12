library ieee;
use ieee.std_logic_1164.all;

package i2c_defs is
  -- commands
  constant CMD_WAIT : std_logic_vector(2 downto 0) := "001";
  constant CMD_BIT0 : std_logic_vector(2 downto 0) := "010";
  constant CMD_BIT1 : std_logic_vector(2 downto 0) := "011";
  constant CMD_START: std_logic_vector(2 downto 0) := "100";
  constant CMD_STOP : std_logic_vector(2 downto 0) := "101";
  constant CMD_RBIT : std_logic_vector(2 downto 0) := "110";

end package i2c_defs;
