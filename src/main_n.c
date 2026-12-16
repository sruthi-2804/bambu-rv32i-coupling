#include <stdio.h>
#include "dot_product_n.h"

/* Software reference for the V2 kernel, and the driver Bambu uses for
 * --generate-tb. Expected result: 240
 *   2*8 + 4*7 + 6*6 + 8*5 + 10*4 + 12*3 + 14*2 + 16*1
 * = 16 + 28 + 36 + 40 + 40 + 36 + 28 + 16 = 240
 *
 * The same operands as the V1 reference, so the V2 result is directly
 * comparable to the 240 that V1 and the Stage A tests produce. */
int main(void)
{
   int a[DP_N_MAX] = {2, 4, 6, 8, 10, 12, 14, 16};
   int b[DP_N_MAX] = {8, 7, 6, 5, 4, 3, 2, 1};

   int result = dot_product(a, b, DP_N_MAX);

   printf("dot_product = %d\n", result);

   if(result != 240)
   {
      printf("FAIL: expected 240, got %d\n", result);
      return 1;
   }
   printf("PASS\n");
   return 0;
}
