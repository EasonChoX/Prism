// SPDX-License-Identifier: MIT
#include <stdio.h>
int main(void) {
    printf("arch=%u\n",(unsigned)(8*sizeof(void*)));
    return 0;
}
