library ieee;
use ieee.std_logic_1164.all;

library neorv32;
use neorv32.neorv32_package.all;

entity neorv32_fft16_top is
  generic (
    CLOCK_FREQUENCY_G : natural := 125000000
  );
  port (
    clk_i     : in  std_ulogic;
    rstn_i    : in  std_ulogic;
    uart_rx_i : in  std_ulogic;
    uart_tx_o : out std_ulogic
  );
end entity;

architecture rtl of neorv32_fft16_top is
begin

  neorv32_inst : entity neorv32.neorv32_top
    generic map (
      CLOCK_FREQUENCY  => CLOCK_FREQUENCY_G,
      BOOT_MODE_SELECT => 0,
      IMEM_EN          => true,
      IMEM_SIZE        => 16*1024,
      DMEM_EN          => true,
      DMEM_SIZE        => 8*1024,
      IO_UART0_EN      => true,
      IO_CFS_EN        => true
    )
    port map (
      -- Global control
      clk_i          => clk_i,
      rstn_i         => rstn_i,
      rstn_ocd_o     => open,
      rstn_wdt_o     => open,

      -- Execution trace
      trace_cpu0_o   => open,
      trace_cpu1_o   => open,

      -- Debug interface
      dmi_req_op_i   => (others => '0'),
      dmi_req_addr_i => (others => '0'),
      dmi_req_data_i => (others => '0'),
      dmi_rsp_data_o => open,
      dmi_rsp_ack_o  => open,

      -- JTAG
      jtag_tck_i     => '0',
      jtag_tdi_i     => '0',
      jtag_tdo_o     => open,
      jtag_tms_i     => '0',

      -- Serial memory controller
      smc_ioen_o     => open,
      smc_sck_o      => open,
      smc_csn_o      => open,
      smc_sdo_o      => open,
      smc_sdi_i      => '0',

      -- External bus
      xbus_adr_o     => open,
      xbus_dat_o     => open,
      xbus_cti_o     => open,
      xbus_tag_o     => open,
      xbus_we_o      => open,
      xbus_sel_o     => open,
      xbus_stb_o     => open,
      xbus_cyc_o     => open,
      xbus_dat_i     => (others => '0'),
      xbus_ack_i     => '0',
      xbus_err_i     => '0',

      -- Stream link
      slink_rx_dat_i => (others => '0'),
      slink_rx_src_i => (others => '0'),
      slink_rx_val_i => '0',
      slink_rx_lst_i => '0',
      slink_rx_rdy_o => open,
      slink_tx_dat_o => open,
      slink_tx_dst_o => open,
      slink_tx_val_o => open,
      slink_tx_lst_o => open,
      slink_tx_rdy_i => '0',

      -- GPIO
      gpio_dir_o     => open,
      gpio_o         => open,
      gpio_i         => (others => '0'),

      -- UART0
      uart0_txd_o    => uart_tx_o,
      uart0_rxd_i    => uart_rx_i,
      uart0_rtsn_o   => open,
      uart0_ctsn_i   => '0',

      -- UART1
      uart1_txd_o    => open,
      uart1_rxd_i    => '1',
      uart1_rtsn_o   => open,
      uart1_ctsn_i   => '0',

      -- SPI
      spi_clk_o      => open,
      spi_dat_o      => open,
      spi_dat_i      => '0',
      spi_csn_o      => open,

      -- SDI
      sdi_clk_i      => '0',
      sdi_dat_o      => open,
      sdi_dat_i      => '0',
      sdi_csn_i      => '1',

      -- TWI
      twi_sda_i      => '1',
      twi_sda_o      => open,
      twi_scl_i      => '1',
      twi_scl_o      => open,

      -- TWD
      twd_sda_i      => '1',
      twd_sda_o      => open,
      twd_scl_i      => '1',

      -- 1-Wire
      onewire_i      => '1',
      onewire_o      => open,

      -- PWM
      pwm_o          => open,

      -- FFT16 CFS conduit
      cfs_in_i       => (others => '0'),
      cfs_out_o      => open,

      -- Other peripherals
      neoled_o       => open,
      mtime_time_o   => open,

      -- Interrupts
      irq_msi_i      => '0',
      irq_mti_i      => '0',
      irq_mei_i      => '0'
    );

end architecture;
