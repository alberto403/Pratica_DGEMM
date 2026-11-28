	.file	"dgemm_blocked.c"
	.text
	.p2align 4
	.globl	dgemm
	.def	dgemm;	.scl	2;	.type	32;	.endef
	.seh_proc	dgemm
dgemm:
	pushq	%r15
	.seh_pushreg	%r15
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
	subq	$72, %rsp
	.seh_stackalloc	72
	.seh_endprologue
	movl	%ecx, %r13d
	movq	%rdx, %rsi
	testl	%ecx, %ecx
	jle	.L15
	movl	%ecx, %eax
	movl	%ecx, %ecx
	leaq	512(%r8), %r10
	xorl	%r8d, %r8d
	sall	$6, %eax
	salq	$3, %rcx
	movslq	%eax, %r14
	leaq	0(,%r14,8), %r11
.L3:
	movq	%r9, (%rsp)
	movq	%rsi, %r15
	xorl	%r12d, %r12d
	movq	%rsi, %rbx
.L12:
	movq	%r10, 8(%rsp)
	movq	%r11, %rdx
	xorl	%eax, %eax
	xorl	%ebp, %ebp
	leaq	64(%r12), %rsi
	movq	%rbx, %r11
.L11:
	movq	(%rsp), %rbx
	movl	%r8d, 28(%rsp)
	leaq	(%r15,%rax,8), %rdi
	movq	%r9, 32(%rsp)
	movq	%r10, 40(%rsp)
	movq	%r14, 48(%rsp)
	movq	%rbx, 16(%rsp)
	movq	%r12, %rbx
.L9:
	movq	%rdx, 56(%rsp)
	movq	8(%rsp), %r9
	movl	$64, %r14d
	movq	16(%rsp), %r10
	.p2align 4
	.p2align 3
.L7:
	vmovupd	(%r10), %ymm4
	vmovupd	32(%r10), %ymm3
	movq	%rdi, %rdx
	leaq	-512(%r9), %r8
	vmovupd	64(%r10), %ymm2
	vmovupd	96(%r10), %ymm1
	.p2align 6
	.p2align 4
	.p2align 3
.L4:
	vbroadcastsd	(%r8), %ymm0
	addq	$8, %r8
	vfmadd231pd	(%rdx), %ymm0, %ymm4
	vfmadd231pd	32(%rdx), %ymm0, %ymm3
	vfmadd231pd	64(%rdx), %ymm0, %ymm2
	vfmadd231pd	96(%rdx), %ymm0, %ymm1
	addq	%rcx, %rdx
	cmpq	%r9, %r8
	jne	.L4
	vmovupd	%ymm4, (%r10)
	leaq	(%r8,%rcx), %r9
	vmovupd	%ymm3, 32(%r10)
	vmovupd	%ymm2, 64(%r10)
	vmovupd	%ymm1, 96(%r10)
	addq	%rcx, %r10
	subl	$1, %r14d
	jne	.L7
	addq	$16, %rbx
	subq	$-128, 16(%rsp)
	movq	56(%rsp), %rdx
	subq	$-128, %rdi
	cmpq	%rbx, %rsi
	jne	.L9
	movq	48(%rsp), %r14
	addq	$64, %rbp
	movl	28(%rsp), %r8d
	addq	$512, 8(%rsp)
	movq	32(%rsp), %r9
	movq	40(%rsp), %r10
	addq	%r14, %rax
	cmpl	%ebp, %r13d
	jg	.L11
	movq	%r11, %rbx
	addq	$512, (%rsp)
	movq	%rdx, %r11
	addq	$512, %r15
	cmpl	%esi, %r13d
	jle	.L10
	movq	%rsi, %r12
	jmp	.L12
.L10:
	addl	$64, %r8d
	movq	%rbx, %rsi
	addq	%rdx, %r10
	addq	%rdx, %r9
	cmpl	%r8d, %r13d
	jg	.L3
	vzeroupper
.L15:
	addq	$72, %rsp
	popq	%rbx
	popq	%rsi
	popq	%rdi
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
	.seh_endproc
	.ident	"GCC: (Rev3, Built by MSYS2 project) 16.2.0"
