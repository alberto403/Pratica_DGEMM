	.file	"dgemm_naive.c"
	.text
	.p2align 4
	.globl	dgemm
	.def	dgemm;	.scl	2;	.type	32;	.endef
	.seh_proc	dgemm
dgemm:
	pushq	%rbp
	.seh_pushreg	%rbp
	pushq	%rdi
	.seh_pushreg	%rdi
	pushq	%rsi
	.seh_pushreg	%rsi
	pushq	%rbx
	.seh_pushreg	%rbx
	.seh_endprologue
	movl	%ecx, %ebx
	testl	%ecx, %ecx
	jle	.L1
	movq	%r9, %rsi
	movl	%ecx, %r9d
	movq	%rdx, %r11
	xorl	%edi, %edi
	salq	$3, %r9
	leaq	(%r8,%r9), %rbp
	.p2align 4
	.p2align 3
.L3:
	movq	%rbp, %rcx
	movq	%rsi, %r8
	xorl	%r10d, %r10d
	.p2align 4
	.p2align 3
.L5:
	movq	%rcx, %rax
	movsd	(%r8), %xmm1
	movq	%r11, %rdx
	subq	%r9, %rax
	.p2align 5
	.p2align 4
	.p2align 3
.L4:
	movsd	(%rdx), %xmm0
	mulsd	(%rax), %xmm0
	addq	$8, %rax
	addq	%r9, %rdx
	addsd	%xmm0, %xmm1
	cmpq	%rax, %rcx
	jne	.L4
	leal	1(%r10), %eax
	movsd	%xmm1, (%r8)
	addq	%r9, %rcx
	addq	%r9, %r8
	cmpl	%eax, %ebx
	je	.L9
	movl	%eax, %r10d
	jmp	.L5
	.p2align 4,,10
	.p2align 3
.L9:
	addq	$8, %r11
	addq	$8, %rsi
	cmpl	%r10d, %edi
	je	.L1
	addl	$1, %edi
	jmp	.L3
.L1:
	popq	%rbx
	popq	%rsi
	popq	%rdi
	popq	%rbp
	ret
	.seh_endproc
	.ident	"GCC: (Rev3, Built by MSYS2 project) 16.2.0"
