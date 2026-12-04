	.file	"dgemm_multicore_bs.c"
	.text
	.p2align 4
	.def	dgemm._omp_fn.0;	.scl	3;	.type	32;	.endef
	.seh_proc	dgemm._omp_fn.0
dgemm._omp_fn.0:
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
	subq	$312, %rsp
	.seh_stackalloc	312
	.seh_endprologue
	movq	16(%rcx), %rdi
	movl	28(%rcx), %eax
	movl	24(%rcx), %esi
	movq	%rdi, 152(%rsp)
	movq	8(%rcx), %rdi
	movl	%eax, 168(%rsp)
	movq	%rdi, 72(%rsp)
	movq	(%rcx), %rdi
	movl	%esi, 128(%rsp)
	movq	%rdi, 56(%rsp)
	testl	%eax, %eax
	jle	.L55
	movl	%eax, %edx
	movl	%eax, %ebx
	imull	%eax, %edx
.L30:
	leaq	300(%rsp), %rax
	xorl	%ecx, %ecx
	movl	$1, %r9d
	movl	$1, %r8d
	movq	%rax, 40(%rsp)
	leaq	296(%rsp), %rax
	movq	%rax, 32(%rsp)
	call	GOMP_loop_nonmonotonic_dynamic_start
	testb	%al, %al
	je	.L9
	movslq	128(%rsp), %r14
	movl	%ebx, %ebp
	movq	%r14, %rax
	movq	%r14, %rdi
	leaq	(%r14,%r14,2), %r12
	movq	%r14, %r13
	salq	$6, %rax
	salq	$4, %rdi
	movq	%rax, 224(%rsp)
	movq	%r14, %rax
	movq	%rdi, %r15
	leaq	0(,%r14,8), %rdi
	salq	$5, %rax
	movq	%rax, %r14
.L8:
	movl	128(%rsp), %eax
	testl	%eax, %eax
	jle	.L4
	movl	296(%rsp), %eax
	movl	300(%rsp), %ecx
	movl	%ebp, 252(%rsp)
	cltd
	movl	%eax, 148(%rsp)
	idivl	%ebp
	movq	%r12, %rbp
	movq	%r13, %r12
	movq	%r15, %r13
	movq	%rdi, %r15
	movl	%edx, %ebx
	movl	%eax, %esi
.L5:
	movl	%ebx, %eax
	movl	128(%rsp), %edi
	movl	%esi, %r11d
	movl	%ebx, 256(%rsp)
	sall	$6, %eax
	sall	$6, %r11d
	movl	%esi, 260(%rsp)
	leal	64(%rax), %edx
	movl	%r11d, 120(%rsp)
	cmpl	%edi, %edx
	movl	%ecx, 264(%rsp)
	cmovg	%edi, %edx
	movl	%edx, %r10d
	movl	%edx, 132(%rsp)
	leal	64(%r11), %edx
	cmpl	%edi, %edx
	cmovg	%edi, %edx
	leal	15(%rax), %edi
	movl	%edi, 172(%rsp)
	movslq	%ebx, %rdi
	movl	%edx, 68(%rsp)
	movq	%rdi, %r8
	movq	%rdi, %rdx
	salq	$6, %rdx
	salq	$9, %r8
	movq	%rdx, %r9
	movq	%rdx, 208(%rsp)
	movq	%r8, %rdx
	movq	56(%rsp), %r8
	addq	%rdx, %r8
	movq	%r8, 240(%rsp)
	movslq	%r11d, %r8
	movq	%r8, %r11
	imulq	%r12, %r11
	leaq	(%r9,%r11), %rdx
	movq	%r11, 136(%rsp)
	movq	152(%rsp), %r11
	leaq	(%r11,%rdx,8), %rdx
	movl	%r10d, %r11d
	movq	%rdx, 216(%rsp)
	leal	-16(%r10), %edx
	subl	%eax, %edx
	movl	%edx, 48(%rsp)
	andl	$-16, %edx
	cmpl	172(%rsp), %r10d
	movl	%eax, %r10d
	leal	16(%rax,%rdx), %edx
	movq	152(%rsp), %rax
	cmovg	%edx, %r10d
	xorl	%ecx, %ecx
	leal	3(%r10), %r9d
	movl	%r10d, 268(%rsp)
	movl	%r9d, 180(%rsp)
	movslq	%r10d, %r9
	leaq	(%rax,%r9,8), %rax
	movq	%r9, 200(%rsp)
	movl	68(%rsp), %r9d
	movq	%rax, 192(%rsp)
	leal	-4(%r11), %eax
	subl	%r10d, %eax
	andl	$-4, %eax
	leal	4(%r10,%rax), %eax
	movl	%eax, 248(%rsp)
	movq	%r8, %rax
	xorl	%r8d, %r8d
	imulq	%r15, %rax
	addq	72(%rsp), %rax
	movq	%rax, 232(%rsp)
	movl	48(%rsp), %eax
	shrl	$4, %eax
	leaq	1(%rax,%rdi,4), %rax
	salq	$4, %rax
	movq	%rax, 160(%rsp)
.L6:
	movl	128(%rsp), %eax
	leal	64(%r8), %r11d
	movl	%r8d, 68(%rsp)
	movl	172(%rsp), %esi
	cmpl	%eax, %r11d
	cmovg	%eax, %r11d
	cmpl	%esi, 132(%rsp)
	jle	.L11
	movl	%r11d, %esi
	movq	72(%rsp), %rdi
	movq	%r13, 80(%rsp)
	movq	%rcx, %r10
	movq	240(%rsp), %rax
	subl	%r8d, %esi
	movq	%r14, 88(%rsp)
	movq	%r12, 96(%rsp)
	movq	216(%rsp), %rdx
	leaq	(%rax,%rcx,8), %rbx
	movq	136(%rsp), %rax
	movq	%r8, 104(%rsp)
	addq	%r8, %rax
	addq	%rsi, %rax
	negq	%rsi
	leaq	(%rdi,%rax,8), %rax
	salq	$3, %rsi
	movl	%r8d, %edi
	movq	%rax, 48(%rsp)
	movq	208(%rsp), %rax
.L12:
	movl	120(%rsp), %ecx
	movq	48(%rsp), %r12
	movq	%rdx, %r13
	movl	%ecx, %r14d
	cmpl	%r9d, %ecx
	jge	.L14
	.p2align 4
	.p2align 3
.L17:
	vmovupd	0(%r13), %ymm2
	vmovupd	32(%r13), %ymm3
	leaq	(%r12,%rsi), %r8
	movq	%rbx, %rcx
	vmovupd	64(%r13), %ymm1
	vmovupd	96(%r13), %ymm4
	cmpl	%edi, %r11d
	jle	.L16
	.p2align 6
	.p2align 4
	.p2align 3
.L13:
	vbroadcastsd	(%r8), %ymm0
	addq	$8, %r8
	vfmadd231pd	(%rcx), %ymm0, %ymm2
	vfmadd231pd	32(%rcx), %ymm0, %ymm3
	vfmadd231pd	64(%rcx), %ymm0, %ymm1
	vfmadd231pd	96(%rcx), %ymm0, %ymm4
	addq	%r15, %rcx
	cmpq	%r12, %r8
	jne	.L13
.L16:
	addl	$1, %r14d
	vmovupd	%ymm2, 0(%r13)
	addq	%r15, %r12
	vmovupd	%ymm3, 32(%r13)
	vmovupd	%ymm1, 64(%r13)
	vmovupd	%ymm4, 96(%r13)
	addq	%r15, %r13
	cmpl	%r14d, %r9d
	jne	.L17
.L14:
	subq	$-128, %rbx
	addq	$16, %rax
	subq	$-128, %rdx
	cmpq	160(%rsp), %rax
	jne	.L12
	movq	80(%rsp), %r13
	movq	88(%rsp), %r14
	movq	%r10, %rcx
	movq	96(%rsp), %r12
	movq	104(%rsp), %r8
.L11:
	movl	268(%rsp), %eax
	movl	180(%rsp), %edi
	cmpl	%edi, 132(%rsp)
	jle	.L18
	movq	200(%rsp), %rsi
	movq	56(%rsp), %rdi
	movq	%r13, 80(%rsp)
	movq	%r14, 88(%rsp)
	leaq	(%rsi,%rcx), %rax
	leaq	(%rdi,%rax,8), %rbx
	movl	%r11d, %eax
	subl	68(%rsp), %eax
	movq	72(%rsp), %rdi
	movq	%rax, %rdx
	movq	136(%rsp), %rax
	movq	%rbx, %r13
	addq	%r8, %rax
	addq	%rdx, %rax
	leaq	(%rdi,%rax,8), %rax
	movl	%r8d, %edi
	movq	%rax, 48(%rsp)
	movq	%rdx, %rax
	movq	%rsi, %rdx
	movq	192(%rsp), %rsi
	negq	%rax
	leaq	0(,%rax,8), %r14
	movq	%r8, %rax
.L19:
	movl	120(%rsp), %ebx
	movq	48(%rsp), %r8
	movq	136(%rsp), %r10
	cmpl	%r9d, %ebx
	jge	.L23
	movq	%rdx, 96(%rsp)
	movq	%rcx, 104(%rsp)
.L22:
	vmovupd	(%rsi,%r10,8), %ymm0
	cmpl	%edi, %r11d
	jle	.L20
	leaq	(%r8,%r14), %rdx
	movq	%r13, %rcx
	.p2align 5
	.p2align 4
	.p2align 3
.L21:
	vbroadcastsd	(%rdx), %ymm1
	addq	$8, %rdx
	vfmadd231pd	(%rcx), %ymm1, %ymm0
	addq	%r15, %rcx
	cmpq	%rdx, %r8
	jne	.L21
.L20:
	addl	$1, %ebx
	vmovupd	%ymm0, (%rsi,%r10,8)
	addq	%r15, %r8
	addq	%r12, %r10
	cmpl	%ebx, %r9d
	jne	.L22
	movq	96(%rsp), %rdx
	movq	104(%rsp), %rcx
.L23:
	addq	$4, %rdx
	addq	$32, %rsi
	addq	$32, %r13
	leal	3(%rdx), %r8d
	cmpl	%r8d, 132(%rsp)
	jg	.L19
	movq	%rax, %r8
	movq	80(%rsp), %r13
	movq	88(%rsp), %r14
	movl	248(%rsp), %eax
.L18:
	cmpl	%eax, 132(%rsp)
	jle	.L24
	cmpl	%r9d, 120(%rsp)
	jge	.L24
	movslq	%eax, %rdi
	movq	56(%rsp), %rdx
	movl	%r8d, 80(%rsp)
	movq	152(%rsp), %rax
	movl	%r8d, 176(%rsp)
	movq	%rcx, 272(%rsp)
	leaq	(%rax,%rdi,8), %rsi
	leaq	(%rdi,%rcx), %rax
	movq	%r8, 280(%rsp)
	leaq	(%rdx,%rax,8), %rax
	movq	%rax, 88(%rsp)
	movq	232(%rsp), %rax
	leaq	(%rax,%r8,8), %rax
	movq	%rax, 184(%rsp)
	movl	%r11d, %eax
	subl	68(%rsp), %eax
	leal	-1(%rax), %edx
	movl	%eax, 104(%rsp)
	shrl	$2, %eax
	movl	%edx, 96(%rsp)
	movl	%eax, %edx
	sall	$2, %eax
	movl	%eax, 124(%rsp)
	salq	$5, %rdx
	addl	%r8d, %eax
	movq	%rdx, 112(%rsp)
	movl	%eax, 144(%rsp)
	movl	%r9d, 68(%rsp)
.L25:
	movq	%rbp, 48(%rsp)
	movq	184(%rsp), %r8
	movq	136(%rsp), %rax
	movl	120(%rsp), %r10d
.L29:
	vmovsd	(%rsi,%rax,8), %xmm1
	cmpl	80(%rsp), %r11d
	jle	.L26
	cmpl	$2, 96(%rsp)
	jbe	.L35
	movq	112(%rsp), %rbx
	movq	88(%rsp), %rdx
	movq	%r8, %rcx
	movq	48(%rsp), %rbp
	leaq	(%rbx,%r8), %r9
	.p2align 4
	.p2align 3
.L28:
	vmovsd	(%rdx,%r13), %xmm2
	vmovsd	(%rdx), %xmm0
	vmovhpd	(%rdx,%rbp,8), %xmm2, %xmm2
	vmovhpd	(%rdx,%r12,8), %xmm0, %xmm0
	vinsertf128	$0x1, %xmm2, %ymm0, %ymm0
	addq	$32, %rcx
	addq	%r14, %rdx
	vmulpd	-32(%rcx), %ymm0, %ymm0
	vaddsd	%xmm0, %xmm1, %xmm1
	vunpckhpd	%xmm0, %xmm0, %xmm3
	vextractf128	$0x1, %ymm0, %xmm0
	vaddsd	%xmm1, %xmm3, %xmm3
	vaddsd	%xmm3, %xmm0, %xmm1
	vunpckhpd	%xmm0, %xmm0, %xmm0
	vaddsd	%xmm0, %xmm1, %xmm1
	cmpq	%r9, %rcx
	jne	.L28
	movq	%rbp, 48(%rsp)
	movl	104(%rsp), %edx
	cmpl	%edx, 124(%rsp)
	je	.L26
	movl	144(%rsp), %edx
.L27:
	movslq	%edx, %r9
	movq	56(%rsp), %rbp
	movq	%r9, %rcx
	addq	%rax, %r9
	imulq	%r12, %rcx
	leaq	(%rdi,%rcx), %rbx
	vmovsd	0(%rbp,%rbx,8), %xmm0
	movq	72(%rsp), %rbp
	vmulsd	0(%rbp,%r9,8), %xmm0, %xmm0
	leal	1(%rdx), %r9d
	vaddsd	%xmm0, %xmm1, %xmm1
	cmpl	%r9d, %r11d
	jle	.L26
	movq	56(%rsp), %rbx
	addq	%r12, %rcx
	addq	%rax, %r9
	addl	$2, %edx
	addq	%rdi, %rcx
	vmovsd	0(%rbp,%r9,8), %xmm0
	vmulsd	(%rbx,%rcx,8), %xmm0, %xmm0
	vaddsd	%xmm0, %xmm1, %xmm1
	cmpl	%edx, %r11d
	jle	.L26
	addq	%r12, %rcx
	addq	%rax, %rdx
	vmovsd	(%rbx,%rcx,8), %xmm0
	vmulsd	0(%rbp,%rdx,8), %xmm0, %xmm0
	vaddsd	%xmm0, %xmm1, %xmm1
.L26:
	vmovsd	%xmm1, (%rsi,%rax,8)
	addl	$1, %r10d
	addq	%r12, %rax
	addq	%r15, %r8
	cmpl	%r10d, 68(%rsp)
	jne	.L29
	addq	$8, 88(%rsp)
	movq	48(%rsp), %rbp
	addq	$8, %rsi
	addq	$1, %rdi
	cmpl	%edi, 132(%rsp)
	jg	.L25
	movl	68(%rsp), %r9d
	movq	272(%rsp), %rcx
	movq	280(%rsp), %r8
.L24:
	addq	224(%rsp), %rcx
	addq	$64, %r8
	cmpl	%r8d, 128(%rsp)
	jg	.L6
	addl	$1, 148(%rsp)
	movl	256(%rsp), %ebx
	movl	260(%rsp), %esi
	movl	264(%rsp), %ecx
	cmpl	148(%rsp), %ecx
	jle	.L56
	addl	$1, %ebx
	leal	1(%rsi), %eax
	cmpl	%ebx, 168(%rsp)
	cmovle	%eax, %esi
	movl	$0, %eax
	cmovle	%eax, %ebx
	jmp	.L5
.L35:
	movl	176(%rsp), %edx
	jmp	.L27
.L56:
	movq	%r15, %rdi
	movq	%r13, %r15
	movq	%r12, %r13
	movq	%rbp, %r12
	movl	252(%rsp), %ebp
	vzeroupper
.L4:
	leaq	300(%rsp), %rdx
	leaq	296(%rsp), %rcx
	call	GOMP_loop_nonmonotonic_dynamic_next
	testb	%al, %al
	jne	.L8
.L9:
	call	GOMP_loop_end_nowait
	nop
	addq	$312, %rsp
	popq	%rbx
	popq	%rsi
	popq	%rdi
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L55:
	xorl	%edx, %edx
	jmp	.L30
	.seh_endproc
	.p2align 4
	.globl	dgemm
	.def	dgemm;	.scl	2;	.type	32;	.endef
	.seh_proc	dgemm
dgemm:
	subq	$72, %rsp
	.seh_stackalloc	72
	.seh_endprologue
	movl	%ecx, %r10d
	leal	126(%rcx), %eax
	movq	%r9, 48(%rsp)
	addl	$63, %r10d
	movq	%r8, 40(%rsp)
	cmovns	%r10d, %eax
	movq	%rdx, 32(%rsp)
	xorl	%r9d, %r9d
	xorl	%r8d, %r8d
	movl	%ecx, 56(%rsp)
	leaq	32(%rsp), %rdx
	leaq	dgemm._omp_fn.0(%rip), %rcx
	sarl	$6, %eax
	movl	%eax, 60(%rsp)
	call	GOMP_parallel
	nop
	addq	$72, %rsp
	ret
	.seh_endproc
	.ident	"GCC: (Rev3, Built by MSYS2 project) 16.2.0"
	.def	GOMP_loop_nonmonotonic_dynamic_start;	.scl	2;	.type	32;	.endef
	.def	GOMP_loop_nonmonotonic_dynamic_next;	.scl	2;	.type	32;	.endef
	.def	GOMP_loop_end_nowait;	.scl	2;	.type	32;	.endef
	.def	GOMP_parallel;	.scl	2;	.type	32;	.endef
