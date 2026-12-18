/*
 * Politecnico di Milano
 * Code created using PandA - Version: PandA 2024.10 - Revision c2ba6936ca2ed63137095fea0b630a1c66e20e63-main - Date 2026-12-18T08:02:05
 * Bambu executed with: /tmp/.mount_bambuqdlH03/usr/bin/bambu -I/home/sruthia/bambu_rv32i/src --top-fname=dot_product --channels-type=MEM_ACC_11 -O0 --clock-period=10 --no-chaining --do-not-chain-memories --serialize-memory-accesses --generate-tb=/home/sruthia/bambu_rv32i/src/main_n.c --tb-param-size=a:32,b:32 --simulate --simulator=VERILATOR --no-clean /home/sruthia/bambu_rv32i/src/dot_product_n.c 
 */

#define _FILE_OFFSET_BITS 64

#define __Inf (1.0 / 0.0)
#define __Nan (0.0 / 0.0)

#ifdef __cplusplus
#undef printf

#include <cstdio>
#include <cstdlib>

typedef bool _Bool;
#else
#include <stdio.h>
#include <stdlib.h>

extern void exit(int status);
#endif

#include <sys/types.h>

#ifdef __AC_NAMESPACE
using namespace __AC_NAMESPACE;
#endif



#ifndef CDECL
#ifdef __cplusplus
#define CDECL extern "C"
#else
#define CDECL
#endif
#endif

#ifndef EXTERN_CDECL
#ifdef __cplusplus
#define EXTERN_CDECL extern "C"
#else
#define EXTERN_CDECL extern
#endif
#endif

#include <mdpi/mdpi_user.h>

CDECL unsigned int dot_product(int*, int*, int);


