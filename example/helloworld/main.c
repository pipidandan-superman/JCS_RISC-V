#include <stdint.h>
#include "../include/utils.h"
#include "../include/uart.h"
#include "../include/xprintf.h"

int mul = 3;
int div = 3;

int main()
{
    uart_init();

    xprintf("hello world\n");

    int i;
    int sum;

    mul = 6;
    sum = 0;

    uint64_t start_cycle, end_cycle;
    uint64_t start_instr, end_instr;
    uint64_t start_bjp, end_bjp;
    uint64_t start_hit, end_hit;

    start_cycle = get_cycle_value();
    start_instr = get_instret_value();
    start_bjp = get_bjpret_value();
    start_hit = get_bjphit_value();

    // sum = 5050
    for (i = 0; i <= 100; i++)
        sum += i;

    // sum = 3775
    for (i = 0; i <= 50; i++)
        sum -= i;

    // sum = 22650
    sum = sum * mul;

    // sum = 7550
    sum = sum / div;

    end_cycle = get_cycle_value();
    end_instr = get_instret_value();
    end_bjp = get_bjpret_value();
    end_hit = get_bjphit_value();

    xprintf("sum: %d\n", sum);
    uint32_t a = end_cycle-start_cycle;
    uint32_t b = end_instr-start_instr;
    uint32_t c = end_bjp-start_bjp;
    uint32_t d = end_hit-start_hit;
    xprintf("cycle: %u\n", a);
    xprintf("instr: %u\n", b);
    xprintf("bjp: %u\n", c);
    xprintf("hit: %u\n", d);


    if (sum == 7550)
        set_test_pass();
    else
        set_test_fail();



    return 0;
}
