#ifndef DOT_PRODUCT_N_H
#define DOT_PRODUCT_N_H

/* Element count used by the software reference and the generated testbench.
 * The hardware takes n as an argument and is not limited to this value. */
#define DP_N_MAX 8

int dot_product(int *a, int *b, int n);

#endif /* DOT_PRODUCT_N_H */
