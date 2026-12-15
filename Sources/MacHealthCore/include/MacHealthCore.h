#ifndef MAC_HEALTH_CORE_H
#define MAC_HEALTH_CORE_H
#include <stdint.h>
#include <stddef.h>
typedef struct { uint64_t user, system, idle, nice; } MMCPU;
typedef struct { uint64_t active, inactive, wired, compressed, speculative, free, purgeable; } MMMemory;
typedef struct { int pid; uint64_t start, cpu, resident; char name[256]; } MMProcess;
int mm_cpu(MMCPU *out);
int mm_memory(MMMemory *out);
int mm_processes(MMProcess *out, int capacity);
int mm_smc_open(void);
void mm_smc_close(void);
double mm_smc_read(const char *key);
int mm_smc_key_count(void);
int mm_smc_key_at(int index, char *out);
double mm_decode(const char *type, const unsigned char *bytes, unsigned size);
// Local configured printer queues only; no jobs, device URIs or serial numbers.
typedef struct { char name[256];char info[256];int is_default;int state; } MMPrinter;
int mm_printers(MMPrinter *out,int capacity);

#endif
