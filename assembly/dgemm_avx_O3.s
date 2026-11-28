	.file	"dgemm_avx.c"
	.text
	.p2align 4
	.globl	dgemm
	.def	dgemm;	.scl	2;	.type	32;	.endef
	.seh_proc	dgemm
dgemm:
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
	movq	%r9, %r11
	movq	%rdx, %rbx
	xorl	%r12d, %r12d
	leaq	0(,%rbp,8), %r8
	leaq	(%rdi,%r8), %r13
	.p2align 4
	.p2align 3
.L3:
	movq	%r13, %rcx
	xorl	%r9d, %r9d
	xorl	%r10d, %r10d
	.p2align 4
	.p2align 3
.L5:
	vmovupd	(%r11,%r9,8), %ymm1
	leaq	(%rdi,%r9,8), %rax
	movq	%rbx, %rdx
	.p2align 5
	.p2align 4
	.p2align 3
.L4:
	vbroadcastsd	(%rax), %ymm0
	vmulpd	(%rdx), %ymm0, %ymm0
	addq	$8, %rax
	addq	%r8, %rdx
	vaddpd	%ymm0, %ymm1, %ymm1
	cmpq	%rax, %rcx
	jne	.L4
	addl	$1, %r10d
	vmovupd	%ymm1, (%r11,%r9,8)
	addq	%r8, %rcx
	addq	%rbp, %r9
	cmpl	%r10d, %esi
	jne	.L5
	addq	$4, %r12
	addq	$32, %r11
	addq	$32, %rbx
	cmpl	%r12d, %esi
	jg	.L3
	vzeroupper
.L9:
	popq	%rbx
	popq	%rsi
	popq	%rdi
	popq	%rbp
	popq	%r12
	popq	%r13
	ret
	.seh_endproc
	.ident	"GCC: (Rev3, Built by MSYS2 project) 16.2.0"
