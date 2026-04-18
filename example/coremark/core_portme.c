#include <stdio.h>
#include <stdlib.h>
#include "coremark.h"
#include "../include/utils.h"
#include "../include/uart.h"
#include "../include/xprintf.h"

#if VALIDATION_RUN
	volatile ee_s32 seed1_volatile=0x3415;
	volatile ee_s32 seed2_volatile=0x3415;
	volatile ee_s32 seed3_volatile=0x66;
#endif

#if PERFORMANCE_RUN
	volatile ee_s32 seed1_volatile=0x0;
	volatile ee_s32 seed2_volatile=0x0;
	volatile ee_s32 seed3_volatile=0x66;
#endif

#if PROFILE_RUN
	volatile ee_s32 seed1_volatile=0x8;
	volatile ee_s32 seed2_volatile=0x8;
	volatile ee_s32 seed3_volatile=0x8;
#endif

volatile ee_s32 seed4_volatile=ITERATIONS;
volatile ee_s32 seed5_volatile=0;

static CORE_TICKS t0, t1;
static CORE_TICKS bjp0, bjp1;
static CORE_TICKS hit0, hit1;
#define scale 12

void start_time(void)
{
  bjp0 = get_bjpret_value();
  hit0 = get_bjphit_value();
  t0 = get_cycle_value();
}

void stop_time(void)
{
  t1 = get_cycle_value();
  bjp1 = get_bjpret_value();
  hit1 = get_bjphit_value();
}


void analyze_bpu(void)
{
  uint32_t bjp_num = (bjp1>>scale)-(bjp0>>scale);
  uint32_t hit_num = (hit1>>scale)-(hit0>>scale);
  ee_printf("Analyze BPU Accuracy:\n");
  ee_printf("Bjp Ret num: %u.\n", bjp_num);
  ee_printf("Bjp Hit num: %u.\n", hit_num);
}

CORE_TICKS get_time(void)
{
  return t1 - t0;
}

secs_ret time_in_secs(CORE_TICKS ticks)
{
  // scale timer down to avoid uint64_t -> double conversion in RV32

  uint32_t delta = ticks >> scale;
  uint32_t freq = CPU_FREQ_HZ >> scale;
  return delta / freq;
}

void portable_init(core_portable *p, int *argc, char *argv[])
{
    uart_init();
    ee_printf("Coremark portable init!\n");
}
