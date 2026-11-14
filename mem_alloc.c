#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <unistd.h>

int main() {
	long page_size = sysconf(_SC_PAGESIZE);
	long total_pages = sysconf(_SC_PHYS_PAGES);
	if (page_size <= 0 || total_pages <= 0) {
		fprintf(stderr, "Cannot retrieve memory information\n");
		return 1;
	}

	uint64_t total_ram = (uint64_t)page_size * (uint64_t)total_pages;

	printf("Page Size:  %ld bytes\n", page_size);
	printf("Total Pages: %ld\n", total_pages);
	printf("Total RAM:  %.2f GiB\n", total_ram / (1024.0 * 1024 * 1024));

	float p;

	printf("\nAllocation percentage (1-100): ");

	if (scanf("%f", &p) != 1 || p <= 0 || p > 100) {
		fprintf(stderr, "Invalid percentage\n");
		return 1;
	}

	int ch;
	while ((ch = getchar()) != '\n' && ch != EOF);
	size_t size = (size_t)((long double)total_ram * (p / 100.0L));

	size -= size % sizeof(int);

	printf("\nRequested: %zu bytes (%.2f MiB)\n", size, size / (1024.0 * 1024));

	volatile int *mem = malloc(size);

	if (mem == NULL) {
		perror("malloc failed");
		return 1;
	}

	printf("malloc() successful!\n");

	size_t count = size / sizeof(int);
	size_t ints_per_page = page_size / sizeof(int);

	for (size_t i = 0; i < count; i += ints_per_page) {
		mem[i] = 1;
	}

	printf("Memory touched successfully.\n");
	printf("Press Enter to release memory...");

	getchar();


	free((void *)mem);
	return 0;
}
