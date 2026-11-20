# Runs the firmware logic on a laptop against a fake board: make -C firmware/test
CC     ?= cc
CFLAGS += -std=c11 -Wall -Wextra -Werror -O1 -I../bf -I.
SRC     = ../bf/bf_switches.c ../bf/bf_detector.c ../bf/bf_listen.c ../bf/bf_cmd.c fake_hw.c test_main.c

test: run_tests
	./run_tests

run_tests: $(SRC) ../bf/*.h fake_hw.h
	$(CC) $(CFLAGS) $(SRC) -lm -o $@

clean:
	rm -f run_tests

.PHONY: test clean
