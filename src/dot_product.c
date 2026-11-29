#include "dot_product.h"

/* HLS kernel: 8-element signed integer dot product.
 * This is the function handed to Bambu via --top-fname=dot_product. */
int dot_product(int *a, int *b)
{
   int i;
   int acc = 0;
   for(i = 0; i < DP_N; i++)
   {
      acc += a[i] * b[i];
   }
   return acc;
}
