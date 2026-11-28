	.file	"dgemm_naive.c"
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
	subq	$24, %rsp
	.seh_stackalloc	24
	.seh_endprologue
	movq	%rdx, 104(%rsp)
	movl	%ecx, %r10d
	movq	%r8, 112(%rsp)
	testl	%ecx, %ecx
	jle	.L1
	movl	%ecx, %r12d
	movl	%ecx, %r8d
	movq	%rdx, %r13
	movq	%r9, %rdx
	shrl	%r12d
	movq	%r8, %r9
	leaq	0(,%r8,8), %rbp
	xorl	%r14d, %r14d
	movl	%r12d, %r15d
	salq	$4, %r9
	addl	%r12d, %r12d
	salq	$4, %r15
	.p2align 4
	.p2align 3
.L3:
	movq	%rdx, %r11
	movq	%rdx, 8(%rsp)
	movq	112(%rsp), %rbx
	xorl	%esi, %esi
	movsd	(%r11), %xmm1
	xorl	%edi, %edi
	cmpl	$1, %r10d
	je	.L8
	.p2align 4
	.p2align 3
.L13:
	leaq	(%r15,%rbx), %rcx
	movq	%r13, %rdx
	movq	%rbx, %rax
	.p2align 6
	.p2align 4
	.p2align 3
.L5:
	movupd	(%rax), %xmm3
	movsd	(%rdx), %xmm0
	movhpd	(%rdx,%r8,8), %xmm0
	addq	$16, %rax
	addq	%r9, %rdx
	mulpd	%xmm3, %xmm0
	addsd	%xmm0, %xmm1
	unpckhpd	%xmm0, %xmm0
	addsd	%xmm0, %xmm1
	cmpq	%rax, %rcx
	jne	.L5
	movl	%r12d, %eax
	cmpl	%r12d, %r10d
	je	.L6
.L4:
	movl	%r10d, %edx
	movq	104(%rsp), %rcx
	imull	%eax, %edx
	addl	%esi, %eax
	movl	%eax, %eax
	addl	%r14d, %edx
	movl	%edx, %edx
	movsd	(%rcx,%rdx,8), %xmm0
	movq	112(%rsp), %rcx
	mulsd	(%rcx,%rax,8), %xmm0
	addsd	%xmm0, %xmm1
.L6:
	leal	1(%rdi), %eax
	movsd	%xmm1, (%r11)
	addl	%r10d, %esi
	addq	%rbp, %r11
	addq	%rbp, %rbx
	cmpl	%eax, %r10d
	je	.L12
	movsd	(%r11), %xmm1
	movl	%eax, %edi
	cmpl	$1, %r10d
	jne	.L13
.L8:
	xorl	%eax, %eax
	jmp	.L4
	.p2align 4,,10
	.p2align 3
.L12:
	movq	8(%rsp), %rdx
	addq	$8, %r13
	addq	$8, %rdx
	cmpl	%edi, %r14d
	je	.L1
	addl	$1, %r14d
	jmp	.L3
.L1:
	addq	$24, %rsp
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
