FLAGS = -Wall -Wextra -O0
CC = gcc

.PHONY: all mem cpu run-mem run-cpu clean run-disk

all: mem cpu

mem: mem_alloc

mem_alloc: mem_alloc.c
	$(CC) $(FLAGS) $< -p -o $@

cpu: cpu_usage

cpu_usage: cpu_usage.c
	gcc -Wall -Wextra -O0 $< -o $@

run-mem:
	./mem_alloc

run-cpu:
	./cpu_usage
run-disk:
	fallocate -l 1G testfile

clean:
	rm -f ./mem_alloc ./cpu_usage ./testfile
