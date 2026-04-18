#include <stdint.h>

#include "../include/utils.h"


uint64_t get_cycle_value()
{
    uint64_t val;

    val = read_csr(cycle);
    val += (uint64_t)(read_csr(cycleh)) << 32;

    return val;
}

uint64_t get_instret_value()
{
    uint64_t val;

    val = read_csr(instret);
    val += (uint64_t)(read_csr(instreth)) << 32;

    return val;
}

uint64_t get_bjpret_value()
{
    uint64_t val;

    val = read_csr(0xcc0);
    val += (uint64_t)(read_csr(0xcc1)) << 32;

    return val;
}

uint64_t get_bjphit_value()
{
    uint64_t val;

    val = read_csr(0xcc2);
    val += (uint64_t)(read_csr(0xcc3)) << 32;

    return val;
}


void busy_wait(uint32_t us)
{
    uint64_t tmp;
    uint32_t count;

    count = us * CPU_FREQ_MHZ;
    tmp = get_cycle_value();

    while (get_cycle_value() < (tmp + count));
}
