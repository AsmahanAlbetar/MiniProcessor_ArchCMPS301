vcom *vhd -2008
vopt work.tb -o tb +acc
vsim tb
add waveadd wave -position insertpoint  \
sim:/tb/DUT/PC_if
add wave -position insertpoint  \
sim:/tb/DUT/Opcode_id
add wave -position insertpoint  \
sim:/tb/DUT/WB_data
add wave -position insertpoint  \
sim:/tb/DUT/MEMWB_WB_sel
add wave -position insertpoint  \
sim:/tb/DUT/MEMWB_RegWrite
add wave -position insertpoint  \
sim:/tb/DUT/MEMWB_imm32
add wave -position insertpoint  \
sim:/tb/DUT/MEMWB_ALU_result
add wave -position insertpoint  \
sim:/tb/DUT/RF/regs
add wave -position insertpoint  \
sim:/tb/DUT/Mem_WriteData
add wave -position insertpoint  \
sim:/tb/DUT/Mem_ReadData
add wave -position insertpoint  \
sim:/tb/DUT/Rsrc1_addr_sel_id
add wave -position insertpoint  \
sim:/tb/DUT/RF_Rsrc1_addr
add wave -position insertpoint  \
sim:/tb/DUT/IDEX_Rsrc1_data
add wave -position insertpoint  \
sim:/tb/DUT/ALU_A
add wave -position insertpoint  \
sim:/tb/DUT/ALU_B
add wave -position insertpoint  \
sim:/tb/DUT/MEMWB_Rdst
add wave -position insertpoint  \
sim:/tb/DUT/STACK_OP_id
add wave -position insertpoint  \
sim:/tb/DUT/MEM/Mem
add wave -position 21  sim:/tb/DUT/SP_out
add wave -position 21  sim:/tb/DUT/SP_write_en

