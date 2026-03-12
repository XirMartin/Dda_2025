-- i2c_master_sim_pkg - simulation model for i2c master

-- multi-master bus arbitration not supported

library ieee;
use ieee.std_logic_1164.all;
use work.i2c_defs.all;

package i2c_master_sim_pkg is
	constant PERIOD : time := 20 ns;

	procedure i2c_init(signal command : out std_logic_vector(2 downto 0));
	procedure i2c_start(signal command : out std_logic_vector(2 downto 0); signal ready : in std_logic);
	procedure i2c_stop(signal command : out std_logic_vector(2 downto 0); signal ready : in std_logic);
	procedure i2c_sendbyte(signal command : out std_logic_vector(2 downto 0); signal ready : in std_logic; signal received_bit : in std_logic; byte : std_logic_vector(7 downto 0); ack : out std_logic);
	procedure i2c_sendbyte(signal command : out std_logic_vector(2 downto 0); signal ready : in std_logic; signal received_bit : in std_logic; byte : std_logic_vector(7 downto 0));
	procedure i2c_receivebyte(signal command : out std_logic_vector(2 downto 0); signal ready : in std_logic; signal received_bit: in std_logic;  byte : out std_logic_vector(7 downto 0); ack : std_logic);

	procedure i2c_reg8_write(signal command : out std_logic_vector(2 downto 0); signal ready : in std_logic; signal received_bit: in std_logic; dev_addr : std_logic_vector(7 downto 0); addr : std_logic_vector(7 downto 0); data : std_logic_vector(7 downto 0));
	procedure i2c_reg8_read(signal command : out std_logic_vector(2 downto 0); signal ready : in std_logic; signal received_bit: in std_logic;
	                       dev_addr : std_logic_vector(7 downto 0); 
						   addr : std_logic_vector(7 downto 0); data : out std_logic_vector(7 downto 0));
	procedure i2c_reg8_write(signal command : out std_logic_vector(2 downto 0); signal ready : in std_logic; signal received_bit: in std_logic;
	                       dev_addr : std_logic_vector(7 downto 0); 
						   addr : std_logic_vector(7 downto 0);
						   len : integer;
						   data0 : std_logic_vector(7 downto 0);
						   data1 : std_logic_vector(7 downto 0) := x"00";
						   data2 : std_logic_vector(7 downto 0) := x"00";
						   data3 : std_logic_vector(7 downto 0) := x"00");
	procedure i2c_reg8_read(signal command : out std_logic_vector(2 downto 0); signal ready : in std_logic; signal received_bit: in std_logic;
	                       dev_addr : std_logic_vector(7 downto 0); 
						   addr : std_logic_vector(7 downto 0);
						   len : integer;
						   data0 : out std_logic_vector(7 downto 0);
						   data1 : out std_logic_vector(7 downto 0);
						   data2 : out std_logic_vector(7 downto 0);
						   data3 : out std_logic_vector(7 downto 0));


end package i2c_master_sim_pkg;
 
package body i2c_master_sim_pkg is

	-- low level phy operations

	procedure i2c_init(signal command : out std_logic_vector(2 downto 0)) is
	begin
    command <= CMD_WAIT;
		wait for PERIOD;
	end procedure;

	procedure i2c_start(signal command : out std_logic_vector(2 downto 0); signal ready : in std_logic) is
	begin
    command <= CMD_START;
    wait until rising_edge(ready);
    command <= CMD_WAIT;
    wait for PERIOD;
	end procedure;

	procedure i2c_stop(signal command : out std_logic_vector(2 downto 0); signal ready : in std_logic) is
	begin
    command <= CMD_STOP;
    wait for PERIOD;
    wait until rising_edge(ready);
    command <= CMD_WAIT;
    wait for PERIOD;
	end procedure;

	procedure i2c_sendbyte(signal command : out std_logic_vector(2 downto 0); signal ready : in std_logic; signal received_bit : in std_logic; byte : std_logic_vector(7 downto 0); ack : out std_logic) is
	begin
		-- data byte
		for i in 7 downto 0 loop
			if byte(i) = '1' then
        command <= CMD_BIT1;
			else
        command <= CMD_BIT0;
			end if;
      wait until rising_edge(ready);
      command <= CMD_WAIT;
      wait for PERIOD;
		end loop;
		-- wait for ack
    command <= CMD_RBIT;
    wait until rising_edge(ready);
    ack := not received_bit;
    command <= CMD_WAIT;
    wait for PERIOD;
	end procedure;

	procedure i2c_sendbyte(signal command : out std_logic_vector(2 downto 0); signal ready : in std_logic; signal received_bit : in std_logic; byte : std_logic_vector(7 downto 0)) is
		 variable ACK : std_logic;
	begin
		i2c_sendbyte(command, ready, received_bit, byte, ACK);
	end procedure;


	procedure i2c_receivebyte(signal command : out std_logic_vector(2 downto 0); signal ready : in std_logic; signal received_bit: in std_logic; byte : out std_logic_vector(7 downto 0); ack : std_logic) is
	begin
		-- data byte
		for i in 7 downto 0 loop
      command <= CMD_RBIT;
      wait until rising_edge(ready);
      byte(i) := received_bit;
      command <= CMD_WAIT;
      wait for PERIOD;
		end loop;
		-- send ack
    if ack = '1' then
      command <= CMD_BIT0;
    else
      command <= CMD_BIT1;
    end if;
    wait until rising_edge(ready);
    command <= CMD_WAIT;
    wait for PERIOD;
	end procedure;

	procedure i2c_reg8_write(signal command : out std_logic_vector(2 downto 0); signal ready : in std_logic; signal received_bit: in std_logic; dev_addr : std_logic_vector(7 downto 0); addr : std_logic_vector(7 downto 0); data : std_logic_vector(7 downto 0)) is
		variable ACK : std_logic;
	begin
		i2c_start(command, ready);
		i2c_sendbyte(command, ready, received_bit, dev_addr, ACK);
		i2c_sendbyte(command, ready, received_bit, addr);
		i2c_sendbyte(command, ready, received_bit, data);
		i2c_stop(command, ready);
		wait for 10 us;
	end procedure;

	procedure i2c_reg8_read(signal command : out std_logic_vector(2 downto 0); signal ready : in std_logic; signal received_bit: in std_logic; dev_addr : std_logic_vector(7 downto 0); addr : std_logic_vector(7 downto 0); data : out std_logic_vector(7 downto 0)) is
		variable ACK : std_logic;
	begin
		i2c_start(command, ready);
		i2c_sendbyte(command, ready, received_bit, dev_addr, ACK);
		i2c_sendbyte(command, ready, received_bit, addr);
		i2c_start(command, ready);
		i2c_sendbyte(command, ready, received_bit, dev_addr or x"01", ACK);
		i2c_receivebyte(command, ready, received_bit, data, '0');
		i2c_stop(command, ready);
		wait for 10 us;
	end procedure;

	procedure i2c_reg8_write(signal command : out std_logic_vector(2 downto 0); signal ready : in std_logic; signal received_bit : in std_logic; 
	                       dev_addr : std_logic_vector(7 downto 0); 
						   addr : std_logic_vector(7 downto 0);
						   len : integer;
						   data0 : std_logic_vector(7 downto 0);
						   data1 : std_logic_vector(7 downto 0) := x"00";
						   data2 : std_logic_vector(7 downto 0) := x"00";
						   data3 : std_logic_vector(7 downto 0) := x"00") is
		variable ACK : std_logic;
	begin
		i2c_start(command, ready);
		i2c_sendbyte(command, ready, received_bit, dev_addr, ACK);
		i2c_sendbyte(command, ready, received_bit, addr);
		if len = 1 then
			i2c_sendbyte(command, ready, received_bit, data0);
		elsif len = 2 then
			i2c_sendbyte(command, ready, received_bit, data0);
			i2c_sendbyte(command, ready, received_bit, data1);
		elsif len = 3 then
			i2c_sendbyte(command, ready, received_bit, data0);
			i2c_sendbyte(command, ready, received_bit, data1);
			i2c_sendbyte(command, ready, received_bit, data2);
		elsif len = 4 then
			i2c_sendbyte(command, ready, received_bit, data0);
			i2c_sendbyte(command, ready, received_bit, data1);
			i2c_sendbyte(command, ready, received_bit, data2);
			i2c_sendbyte(command, ready, received_bit, data3);
		else
			assert false report "Unsupported len" severity failure;
		end if;
		i2c_stop(command, ready);
		wait for 10 us;
	end procedure;

	procedure i2c_reg8_read(signal command : out std_logic_vector(2 downto 0); signal ready : in std_logic; signal received_bit: in std_logic;
	                       dev_addr : std_logic_vector(7 downto 0); 
						   addr : std_logic_vector(7 downto 0);
						   len : integer;
						   data0 : out std_logic_vector(7 downto 0);
						   data1 : out std_logic_vector(7 downto 0);
						   data2 : out std_logic_vector(7 downto 0);
						   data3 : out std_logic_vector(7 downto 0)) is
		variable ACK : std_logic;
	begin
		i2c_start(command, ready);
		i2c_sendbyte(command, ready, received_bit, dev_addr, ACK);
		i2c_sendbyte(command, ready, received_bit, addr);
		i2c_start(command, ready);
		i2c_sendbyte(command, ready, received_bit, dev_addr or x"01", ACK);
		if len = 1 then
			i2c_receivebyte(command, ready, received_bit, data0, '0');
		elsif len = 2 then
			i2c_receivebyte(command, ready, received_bit, data0, '1');
			i2c_receivebyte(command, ready, received_bit, data1, '0');
		elsif len = 3 then
			i2c_receivebyte(command, ready, received_bit, data0, '1');
			i2c_receivebyte(command, ready, received_bit, data1, '1');
			i2c_receivebyte(command, ready, received_bit, data2, '0');
		elsif len = 4 then
			i2c_receivebyte(command, ready, received_bit, data0, '1');
			i2c_receivebyte(command, ready, received_bit, data1, '1');
			i2c_receivebyte(command, ready, received_bit, data2, '1');
			i2c_receivebyte(command, ready, received_bit, data3, '0');
		else
			assert false report "Unsupported len" severity failure;
		end if;
		i2c_stop(command, ready);
		wait for 10 us;
	end procedure;

end;
