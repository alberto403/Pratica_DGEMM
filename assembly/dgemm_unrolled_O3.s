	.file	"dgemm_unrolled.c"
	.text
	.p2align 4
	.globl	dgemm
	.def	dgemm;	.scl	2;	.type	32;	.endef
	.seh_proc	dgemm
dgemm:
	pushq	%r14
	.seh_pushreg	%r14
	pushq	%r13
	.seh_pushreg	%r13
	pushq	%r12
	.seh_pushreg	%r12
	pushq	%rbp
	.seh_pushreg	%rbp
	pushq	%rdi
	.seh_pushreg	%rdi
	pushq	%rsi
	.seh_pushreg	%rsi
	pushq	%rbx
	.seh_pushreg	%rbx
	.seh_endprologue
	movl	%ecx, %esi
	movq	%r8, %rdi
	testl	%ecx, %ecx
	jle	.L9
	movl	%ecx, %ebp
	movq	%rdx, %rbx
	movq	%r9, %r12
	xorl	%r13d, %r13d
	leaq	0(,%rbp,8), %r8
	leaq	(%rdi,%r8), %r14
.L3:
	movq	%r14, %rcx
	movq	%r12, %r9
	xorl	%r11d, %r11d
	xorl	%r10d, %r10d
	.p2align 4
	.p2align 3
.L6:
	vmovupd	(%r9), %ymm4
	vmovupd	32(%r9), %ymm3
	leaq	(%rdi,%r11,8), %rdx
	movq	%rbx, %rax
	vmovupd	64(%r9), %ymm2
	vmovupd	96(%r9), %ymm1
	.p2align 6
	.p2align 4
	.p2align 3
.L4:
	vbroadcastsd	(%rdx), %ymm0
	addq	$8, %rdx
	vfmadd231pd	(%rax), %ymm0, %ymm4
	vfmadd231pd	32(%rax), %ymm0, %ymm3
	vfmadd231pd	64(%rax), %ymm0, %ymm2
	vfmadd231pd	96(%rax), %ymm0, %ymm1
	addq	%r8, %rax
	cmpq	%rdx, %rcx
	jne	.L4
	addl	$1, %r10d
	vmovupd	%ymm4, (%r9)
	addq	%rbp, %r11
	addq	%r8, %rcx
	vmovupd	%ymm3, 32(%r9)
	vmovupd	%ymm2, 64(%r9)
	vmovupd	%ymm1, 96(%r9)
	addq	%r8, %r9
	cmpl	%r10d, %esi
	jne	.L6
	addq	$16, %r13
	subq	$-128, %rbx
	subq	$-128, %r12
	cmpl	%r13d, %esi
	jg	.L3
	vzeroupper
.L9:
	popq	%rbx
	popq	%rsi
	popq	%rdi
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	ret
	.seh_endproc
	.ident	"GCC: (Rev3, Built by MSYS2 project) 16.2.0"
