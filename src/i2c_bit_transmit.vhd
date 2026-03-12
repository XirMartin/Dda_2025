library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;
use work.i2c_defs.all;

entity i2c_bit_transmit is
  generic (
    CLK_FREQ_HZ: integer := 50_000_000;  -- Clock frequency in Hz
    I2C_FREQ_HZ: integer := 100_000       -- I2C clock frequency in Hz
  );
  port (
    clk, rst: in std_logic;
    -- control interface
    command: in std_logic_vector(2 downto 0);
    ready: out std_logic;
    -- input bit read from bus
    received_bit: out std_logic;
    -- bus lines
    scl: inout std_logic;
    sda: inout std_logic
  );
end entity i2c_bit_transmit;

architecture rtl of i2c_bit_transmit is

  constant CICLOS_POR_BIT: integer := CLK_FREQ_HZ / I2C_FREQ_HZ;
  type state_t is (S_IDLE, S_PRE, S_BIT_A, S_BIT_B, S_POST, S_END);
  signal state_nxt, state: state_t;
  signal count_nxt, count: integer;
  signal sclout_nxt, sclout: std_logic;
  signal sdaout_nxt, sdaout: std_logic;
  signal sdaread_nxt, sdaread: std_logic;
  signal sclread_nxt, sclread: std_logic;
  signal sclin, sdain: std_logic;
  signal count_reset: std_logic;
  signal received_bit_nxt: std_logic;

begin

  -- i2c bidirectional lines
  sdain <= sda;
  -- First attempt, it might drive '1' to sda and scl:
  -- sda <= sdaout when sdaread = '0' else 'Z';
  -- Fix:
  -- Attempt to adadpt to:
  -- https://adaptivesupport.amd.com/s/article/1651?language=en_US
  -- (from Xilinx, I didn't find something similar from intel)
  -- without having to change the rest of the code
  sda <= '0' when (not sdaread) and (not sdaout) else 'Z'; 
  sclin <= scl;
  -- Apply the same idea to scl
  -- scl <= sclout when sclread = '0' else 'Z';
  scl <= '0' when (not sclread) and (not sclout) else 'Z';


  registros: process(clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        state <= S_IDLE;
        count <= 0;
        sclread <= '1';
        sclout <= '1';
        sdaout <= '1';
        sdaread <= '1';
        sclread <= '1';
        received_bit <= '0';
      else
        state <= state_nxt;
        count <= count_nxt;
        sclread <= sclread_nxt;
        sclout <= sclout_nxt;
        sdaout <= sdaout_nxt;
        sdaread <= sdaread_nxt;
        received_bit <= received_bit_nxt;
      end if;
    end if;
 end process;

  next_state_logic: process(all)
  begin
    -- Default assignments
    state_nxt <= state;
    count_reset <= '0';
    case state is
      when S_IDLE =>
        if command /= CMD_WAIT then
          state_nxt <= S_PRE;
          count_reset <= '1';
        end if;
      when S_PRE =>
        if count = CICLOS_POR_BIT*3/10  then
          state_nxt <= S_BIT_A;
        end if;
      when S_BIT_A =>
        if count = CICLOS_POR_BIT*5/10 then
          state_nxt <= S_BIT_B;
        end if;
      when S_BIT_B =>
        if count = CICLOS_POR_BIT*7/10 then
          state_nxt <= S_POST;
        end if;
      when S_POST =>
        if count = CICLOS_POR_BIT then
          state_nxt <= S_END;
        end if;
      when S_END =>
        count_reset <= '1';
        if command = CMD_WAIT then
          state_nxt <= S_IDLE;
        end if;
      when others =>
        state_nxt <= S_IDLE;
    end case;
  end process;

  -- clk cycle counter
  count_nxt <= 0 when count_reset else
               count + 1 when count <= CICLOS_POR_BIT else
               count;

  ready <= '1' when state = S_END else '0';
  
  output_logic: process(all)
  begin
    sclread_nxt <= sclread;
    sdaread_nxt <= sdaread;
    sdaout_nxt <= sdaout;
    sclout_nxt <= sclout;
    received_bit_nxt <= received_bit;
    case command is
      when CMD_WAIT =>
        null;
      when CMD_START =>
        sdaread_nxt <= '0';
        sclread_nxt <= '0';
        sclout_nxt <= '1';
        case state is
          when S_PRE =>
            sdaout_nxt <= '1';
            sclout_nxt <= '1';
          when S_BIT_A =>
            sdaout_nxt <= '1';
            sclout_nxt <= '1';
          when S_BIT_B =>
            sdaout_nxt <= '0';
            sclout_nxt <= '1';
          when S_POST =>
            sdaout_nxt <= '0';
            sclout_nxt <= '1';
          when others =>
            null;
        end case;
      when CMD_STOP =>
        sdaread_nxt <= '0';
        sclread_nxt <= '0';
        sclout_nxt <= '1';
        case state is
          when S_IDLE =>
            sdaout_nxt <= '0';
            sclout_nxt <= '0';
          when S_PRE =>
            sdaout_nxt <= '0';
            sclout_nxt <= '1';
          when S_BIT_A =>
            sdaout_nxt <= '0';
            sclout_nxt <= '1';
          when S_BIT_B =>
            sdaout_nxt <= '1';
            sclout_nxt <= '1';
          when S_POST =>
            sdaout_nxt <= '1';
            sclout_nxt <= '1';
          when others =>
            null;
        end case;
      when CMD_BIT0 =>
        sdaread_nxt <= '0';
        sdaout_nxt <= '0';
        sclread_nxt <= '0';
        case state is
          when S_IDLE =>
            sclout_nxt <= '0';
          when S_PRE =>
            sclout_nxt <= '0';
          when S_BIT_A =>
            sclout_nxt <= '1';
          when S_BIT_B =>
            sclout_nxt <= '1';
          when S_POST =>
            sclout_nxt <= '0';
          when others =>
            null;
        end case;
      when CMD_BIT1 =>
        sdaread_nxt <= '0';
        sdaout_nxt <= '1';
        sclread_nxt <= '0';
        case state is
          when S_IDLE =>
            sclout_nxt <= '0';
          when S_PRE =>
            sclout_nxt <= '0';
          when S_BIT_A =>
            sclout_nxt <= '1';
          when S_BIT_B =>
            sclout_nxt <= '1';
          when S_POST =>
            sclout_nxt <= '0';
          when others =>
            null;
        end case;
      when CMD_RBIT =>
        sdaread_nxt <= '1';
        sdaout_nxt <= '1';
        sclread_nxt <= '0';
        case state is
          when S_PRE =>
            sclout_nxt <= '0';
          when S_BIT_A =>
            sclout_nxt <= '1';
            received_bit_nxt <= to_ux01(sdain);
          when S_BIT_B =>
            sclout_nxt <= '1';
          when S_POST =>
            sclout_nxt <= '0';
          when others =>
            null;
        end case;
      when others =>
    end case;
  end process;

end architecture rtl;
