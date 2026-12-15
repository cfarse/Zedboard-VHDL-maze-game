#============================================================================
# ZedBoard XDC – Gioco labirinto con MPU6050 e HDMI ADV7511
# Pulsanti onboard: BTNU, BTNL, BTNR, BTNC, BTND
# MPU6050 su Pmod JA con pull-up esterni da 4.7k (nessun PULLUP interno)
#============================================================================

# ---------------------------------------------------------------------------
# Clock di sistema 100 MHz (oscillatore onboard)
# ---------------------------------------------------------------------------
set_property PACKAGE_PIN Y9 [get_ports clk]
set_property IOSTANDARD LVCMOS33 [get_ports clk]
create_clock -period 10.000 -name sys_clk [get_ports clk]

# ---------------------------------------------------------------------------
# Clock generato da MMCM
# ---------------------------------------------------------------------------
create_generated_clock -name clk_pixel \
    -source [get_pins mmcm_inst/CLKIN1] \
    -divide_by 25 -multiply_by 6.3 \
    [get_pins mmcm_inst/CLKOUT0]

# ---------------------------------------------------------------------------
# Clock soprastanti asincroni =>
# ---------------------------------------------------------------------------
set_clock_groups -asynchronous \
    -group [get_clocks -include_generated_clocks sys_clk] \
    -group [get clocks -include_generated_clocks clk_pixel]

# ---------------------------------------------------------------------------
# Reset di sistema – mappato su SW0 (F22), opzionale.
# Se non usi un reset esterno, commenta queste due righe e rimuovi
# la porta 'rst' dal top-level.
# ---------------------------------------------------------------------------
set_property PACKAGE_PIN F22 [get_ports rst]
set_property IOSTANDARD LVCMOS18 [get_ports rst]
# set_property PULLUP true [get_ports rst]

# ---------------------------------------------------------------------------
# Pulsanti onboard (Bank 34 – LVCMOS18)
#   BTNU (T18) -> btn_start_raw
#   BTNL (N15) -> btn_home_raw
#   BTNR (R18) -> btn_colorblind_raw
#   BTND (R16) -> btn_physics_raw
#   BTNC (P16) -> btn_reset_raw
# ---------------------------------------------------------------------------
set_property PACKAGE_PIN T18 [get_ports btn_start_raw]
set_property PACKAGE_PIN N15 [get_ports btn_home_raw]
set_property PACKAGE_PIN R18 [get_ports btn_colorblind_raw]
set_property PACKAGE_PIN R16 [get_ports btn_physics_raw]
set_property PACKAGE_PIN P16 [get_ports btn_reset_raw]

set_property IOSTANDARD LVCMOS18 [get_ports btn_start_raw]
set_property IOSTANDARD LVCMOS18 [get_ports btn_home_raw]
set_property IOSTANDARD LVCMOS18 [get_ports btn_colorblind_raw]
set_property IOSTANDARD LVCMOS18 [get_ports btn_physics_raw]
set_property IOSTANDARD LVCMOS18 [get_ports btn_reset_raw]

# ---------------------------------------------------------------------------
# MPU6050 – bus I2C su Pmod JA
#   JA1 (Y11) -> mpu_scl
#   JA2 (AA11) -> mpu_sda
# Pull-up esterni da 4.7k: NON dichiarare PULLUP interno.
# ---------------------------------------------------------------------------
set_property PACKAGE_PIN Y11  [get_ports mpu_scl]
set_property PACKAGE_PIN AA11 [get_ports mpu_sda]
set_property IOSTANDARD LVCMOS33 [get_ports mpu_scl]
set_property IOSTANDARD LVCMOS33 [get_ports mpu_sda]

# ---------------------------------------------------------------------------
# HDMI – ADV7511 (Bank 35, 3.3 V)
# Pin da ZedBoard Hardware User's Guide, Table 7
# ---------------------------------------------------------------------------
# Clock pixel
set_property PACKAGE_PIN W18 [get_ports hdmi_clk]
set_property IOSTANDARD LVCMOS33 [get_ports hdmi_clk]

# Sync e Data Enable
set_property PACKAGE_PIN U16 [get_ports hdmi_de]
set_property PACKAGE_PIN V17 [get_ports hdmi_hsync]
set_property PACKAGE_PIN W17 [get_ports hdmi_vsync]

set_property IOSTANDARD LVCMOS33 [get_ports hdmi_de]
set_property IOSTANDARD LVCMOS33 [get_ports hdmi_hsync]
set_property IOSTANDARD LVCMOS33 [get_ports hdmi_vsync]

# Dati 16 bit (D0…D15)
set_property PACKAGE_PIN Y13  [get_ports {hdmi_data[0]}]
set_property PACKAGE_PIN AA12 [get_ports {hdmi_data[1]}]
set_property PACKAGE_PIN AA14 [get_ports {hdmi_data[2]}]
set_property PACKAGE_PIN Y14  [get_ports {hdmi_data[3]}]
set_property PACKAGE_PIN AB15 [get_ports {hdmi_data[4]}]
set_property PACKAGE_PIN AB16 [get_ports {hdmi_data[5]}]
set_property PACKAGE_PIN AA16 [get_ports {hdmi_data[6]}]
set_property PACKAGE_PIN AB17 [get_ports {hdmi_data[7]}]
set_property PACKAGE_PIN AA17 [get_ports {hdmi_data[8]}]
set_property PACKAGE_PIN Y15  [get_ports {hdmi_data[9]}]
set_property PACKAGE_PIN W13  [get_ports {hdmi_data[10]}]
set_property PACKAGE_PIN W15  [get_ports {hdmi_data[11]}]
set_property PACKAGE_PIN V15  [get_ports {hdmi_data[12]}]
set_property PACKAGE_PIN U17  [get_ports {hdmi_data[13]}]
set_property PACKAGE_PIN V14  [get_ports {hdmi_data[14]}]
set_property PACKAGE_PIN V13  [get_ports {hdmi_data[15]}]

set_property IOSTANDARD LVCMOS33 [get_ports {hdmi_data[*]}]

# I2C di configurazione ADV7511 (pull-up già presenti sulla scheda)
set_property PACKAGE_PIN AA18 [get_ports hdmi_scl]
set_property PACKAGE_PIN Y16  [get_ports hdmi_sda]
set_property IOSTANDARD LVCMOS33 [get_ports hdmi_scl]
set_property IOSTANDARD LVCMOS33 [get_ports hdmi_sda]

# Hot Plug Detect
set_property PACKAGE_PIN W16 [get_ports hdmi_hpd]
set_property IOSTANDARD LVCMOS33 [get_ports hdmi_hpd]

# ---------------------------------------------------------------------------
# Debug (opzionale) – LED onboard.
# Se non colleghi i segnali dbg_*, commenta queste righe o rimuovili
# dal top-level.
# ---------------------------------------------------------------------------
# set_property PACKAGE_PIN T22 [get_ports {dbg_state[0]}]
# set_property PACKAGE_PIN T21 [get_ports {dbg_state[1]}]
# set_property PACKAGE_PIN U22 [get_ports dbg_winner]
# set_property IOSTANDARD LVCMOS33 [get_ports {dbg_state[*]}]
# set_property IOSTANDARD LVCMOS33 [get_ports dbg_winner]
