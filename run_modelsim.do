# ModelSim DO file for AXI4-Lite simulation

# Create work library if it doesn't exist
if {[file exists work]} {
    vdel -lib work -all
}
vlib work

# Compile SystemVerilog files
vlog -sv axilite_slave.sv
vlog -sv axilite_slave_tb.sv

# Start simulation
vsim -voptargs=+acc work.axilite_slave_tb

# Add waves - organized by AXI channels
add wave -divider "Clock and Reset"
add wave -format logic /axilite_slave_tb/clk
add wave -format logic /axilite_slave_tb/rst_n

add wave -divider "Write Address Channel"
add wave -format hex /axilite_slave_tb/AWADDR
add wave -format logic /axilite_slave_tb/AWVALID
add wave -format logic /axilite_slave_tb/AWREADY

add wave -divider "Write Data Channel"
add wave -format hex /axilite_slave_tb/WDATA
add wave -format logic /axilite_slave_tb/WVALID
add wave -format logic /axilite_slave_tb/WREADY

add wave -divider "Write Response Channel"
add wave -format hex /axilite_slave_tb/BRESP
add wave -format logic /axilite_slave_tb/BVALID
add wave -format logic /axilite_slave_tb/BREADY

add wave -divider "Read Address Channel"
add wave -format hex /axilite_slave_tb/ARADDR
add wave -format logic /axilite_slave_tb/ARVALID
add wave -format logic /axilite_slave_tb/ARREADY

add wave -divider "Read Data Channel"
add wave -format hex /axilite_slave_tb/RDATA
add wave -format hex /axilite_slave_tb/RRESP
add wave -format logic /axilite_slave_tb/RVALID
add wave -format logic /axilite_slave_tb/RREADY

add wave -divider "Internal State"
add wave -format logic /axilite_slave_tb/dut/aw_captured
add wave -format logic /axilite_slave_tb/dut/w_captured
add wave -format logic /axilite_slave_tb/dut/ar_captured
add wave -format dec /axilite_slave_tb/dut/write_delay_cnt
add wave -format dec /axilite_slave_tb/dut/read_delay_cnt

# Configure wave window
configure wave -namecolwidth 250
configure wave -valuecolwidth 100
configure wave -justifyvalue left
configure wave -signalnamewidth 1

# Run simulation
run -all

# Zoom to fit
wave zoom full