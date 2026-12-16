#include "dot_product_n.h"

/* HLS kernel: variable-length signed integer dot product.
 *
 * This is the V2 kernel. The element count is a real argument so that DOTACC
 * can pass it in rs2, as the research proposal requires; the V1 kernel in
 * dot_product.c has it fixed at DP_N and is kept for reproducing V1.
 *
 * The function name is unchanged so --top-fname=dot_product still applies and
 * the generated module is still called dot_product. The generated top gains one
 * extra scalar input port, n, alongside the existing a and b. */
int dot_product(int *a, int *b, int n)
{
   int i;
   int acc = 0;
   for(i = 0; i < n; i++)
   {
      acc += a[i] * b[i];
   }
   return acc;
}
