
#define _POSIX_C_SOURCE 200809L

#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <unistd.h>
#include <pthread.h>
#include <time.h>

#define PERIOD_MS 100
#define BUSY_MS    90

static struct timespec add_ms(struct timespec t, long ms) {
    t.tv_nsec += ms * 1000000L;
    t.tv_sec += t.tv_nsec / 1000000000L;
    t.tv_nsec %= 1000000000L;
    return t;
}

static int time_before(struct timespec a, struct timespec b) {
    return a.tv_sec < b.tv_sec ||
          (a.tv_sec == b.tv_sec && a.tv_nsec < b.tv_nsec);
}

void *cpu_worker(void *arg) {
    volatile uint64_t x = (uintptr_t)arg + 1;

    struct timespec sleep_time = {
        .tv_sec = 0,
        .tv_nsec = (PERIOD_MS - BUSY_MS) * 1000000L
    };

    while (1) {
        struct timespec start, deadline, now;

        clock_gettime(CLOCK_MONOTONIC, &start);
        deadline = add_ms(start, BUSY_MS);

        // Busy: consume CPU time
        do {
            x = x * 2862933555777941757ULL + 3037000493ULL;
            clock_gettime(CLOCK_MONOTONIC, &now);
        } while (time_before(now, deadline));

        // Idle: sleep
        nanosleep(&sleep_time, NULL);
    }

    return NULL;
}

int main(void) {
    long cpu_count = sysconf(_SC_NPROCESSORS_ONLN);

    if (cpu_count <= 0) {
        perror("sysconf");
        return 1;
    }

    printf("Online CPUs: %ld\n", cpu_count);
    printf("Target CPU utilization: ~%d%% per CPU\n", (int)BUSY_MS);

    pthread_t *threads = calloc(cpu_count, sizeof(pthread_t));

    if (!threads) {
        perror("calloc");
        return 1;
    }

    for (long i = 0; i < cpu_count; i++) {
        int ret = pthread_create(
            &threads[i],
            NULL,
            cpu_worker,
            (void *)(uintptr_t)i
        );

        if (ret != 0) {
            fprintf(stderr, "pthread_create failed: %d\n", ret);
            free(threads);
            return 1;
        }
    }

    printf("CPU workers started. Press Ctrl+C to stop.\n");

    for (long i = 0; i < cpu_count; i++) {
        pthread_join(threads[i], NULL);
    }

    free(threads);
    return 0;
}

