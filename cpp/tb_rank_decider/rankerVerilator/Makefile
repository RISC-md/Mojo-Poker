TOP = rank_decider
SV_FILES = $(HOME)/Mojo-Poker/rtl/poker_pkg/poker_pkg.sv \
           $(HOME)/Mojo-Poker/rtl/rank_decider/rank_decider.sv

CPP_FILES = $(HOME)/Mojo-Poker/cpp/tb_rank_decider/tb_rank_decider.cpp
VCD_FILES = rank_decider.vcd

VERILATOR_FLAGS = -Wall -Wno-fatal --cc --exe --build --trace -j 0 --top-module $(TOP)

all: sim

sim: build
	./obj_dir/V$(TOP)

build:
	verilator $(VERILATOR_FLAGS) $(SV_FILES) $(CPP_FILES)

wave: sim
	gtkwave $(VCD_FILES) &

clean:
	rm -rf obj_dir $(VCD_FILES)

.PHONY: all sim build wave clean