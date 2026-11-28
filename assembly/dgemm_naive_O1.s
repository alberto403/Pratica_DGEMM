	.file	"dgemm_naive.c"
	.text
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
	movl	%ecx, %edi
	movq	%rdx, %rbx
	movq	%r8, %r13
	movq	%r9, %rbp
	testl	%ecx, %ecx
	jle	.L1
	movslq	%ecx, %rax
	leaq	0(,%rax,8), %r8
	addq	%r8, %r13
	negq	%rax
	leaq	0(,%rax,8), %rsi
	movl	$0, %r12d
	movl	$0, %r14d
	jmp	.L3
.L6:
	movl	%eax, %r10d
.L5:
	movq	%r9, %r11
	movsd	(%r9), %xmm1
	leaq	(%rcx,%rsi), %rax
	movq	%rbx, %rdx
	.p2align 5
.L4:
	movsd	(%rdx), %xmm0
	mulsd	(%rax), %xmm0
	addsd	%xmm0, %xmm1
	addq	%r8, %rdx
	addq	$8, %rax
	cmpq	%rcx, %rax
	jne	.L4
	movsd	%xmm1, (%r11)
	leal	1(%r10), %eax
	addq	%r8, %r9
	addq	%r8, %rcx
	cmpl	%eax, %edi
	jne	.L6
	leal	1(%r12), %eax
	addq	$8, %rbx
	addq	$8, %rbp
	cmpl	%r10d, %r12d
	je	.L1
	movl	%eax, %r12d
.L3:
	movq	%r13, %rcx
	movq	%rbp, %r9
	movl	%r14d, %r10d
	jmp	.L5
.L1:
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
