	.file	"dgemm_final.c"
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
	subq	$536, %rsp
	.seh_stackalloc	536
	vmovups	%xmm6, 368(%rsp)
	.seh_savexmm	%xmm6, 368
	vmovups	%xmm7, 384(%rsp)
	.seh_savexmm	%xmm7, 384
	vmovups	%xmm8, 400(%rsp)
	.seh_savexmm	%xmm8, 400
	vmovups	%xmm9, 416(%rsp)
	.seh_savexmm	%xmm9, 416
	vmovups	%xmm10, 432(%rsp)
	.seh_savexmm	%xmm10, 432
	vmovups	%xmm11, 448(%rsp)
	.seh_savexmm	%xmm11, 448
	vmovups	%xmm12, 464(%rsp)
	.seh_savexmm	%xmm12, 464
	vmovups	%xmm13, 480(%rsp)
	.seh_savexmm	%xmm13, 480
	vmovups	%xmm14, 496(%rsp)
	.seh_savexmm	%xmm14, 496
	vmovups	%xmm15, 512(%rsp)
	.seh_savexmm	%xmm15, 512
	.seh_endprologue
	movq	16(%rcx), %rbx
	movl	36(%rcx), %eax
	movl	28(%rcx), %edx
	movl	32(%rcx), %r14d
	movq	%rbx, 240(%rsp)
	movq	8(%rcx), %rbx
	movl	%eax, 204(%rsp)
	movq	%rbx, 208(%rsp)
	movq	(%rcx), %rbx
	movq	%rbx, 168(%rsp)
	movl	24(%rcx), %ebx
	movl	%ebx, 160(%rsp)
	testl	%edx, %edx
	jle	.L31
	testl	%eax, %eax
	jle	.L31
	imull	%eax, %edx
	movl	%eax, %r15d
.L28:
	leaq	364(%rsp), %rax
	xorl	%ecx, %ecx
	movl	$1, %r9d
	movl	$1, %r8d
	movq	%rax, 40(%rsp)
	leaq	360(%rsp), %rax
	movq	%rax, 32(%rsp)
	call	GOMP_loop_nonmonotonic_dynamic_start
	testb	%al, %al
	je	.L10
	movslq	160(%rsp), %rbp
	movl	%r15d, 312(%rsp)
	vpxor	%xmm4, %xmm4, %xmm4
	leaq	0(%rbp,%rbp,4), %rdx
	leaq	0(%rbp,%rbp,2), %rax
	movq	%rbp, %rdi
	movq	%rbp, %r13
	leaq	0(,%rdx,8), %rbx
	leaq	0(,%rax,8), %rsi
	addq	%rax, %rax
	salq	$5, %r13
	movq	%rbx, 288(%rsp)
	leaq	0(,%rbp,8), %rbx
	salq	$4, %rdi
	movq	%r13, %r12
	movq	%rbx, 248(%rsp)
	movq	%rbp, %rbx
	movq	%rdi, %r13
	salq	$8, %rbx
	movq	%rax, 296(%rsp)
	movq	%rbx, 280(%rsp)
.L9:
	movl	160(%rsp), %ebx
	testl	%ebx, %ebx
	jle	.L5
	movl	360(%rsp), %edi
	leal	-256(%rbx), %ecx
	movl	364(%rsp), %r8d
	movl	%edi, %eax
	movl	%edi, 188(%rsp)
	movq	%rsi, %rdi
	cltd
	idivl	312(%rsp)
	movl	%eax, %r10d
	leal	(%rax,%rax), %eax
	movl	%eax, 236(%rsp)
	leal	-1(%rbx), %eax
	xorb	%al, %al
	subl	%eax, %ecx
	movl	%ecx, 308(%rsp)
.L6:
	movl	236(%rsp), %eax
	addl	%r10d, %eax
	sall	$9, %eax
	movslq	%eax, %rbx
	movl	160(%rsp), %eax
	subl	%ebx, %eax
	testl	%eax, %eax
	jle	.L12
	movl	%edx, %ecx
	movl	160(%rsp), %esi
	imull	%r14d, %ecx
	movl	%esi, %r9d
	subl	%ecx, %r9d
	cmpl	%r14d, %r9d
	movl	%r9d, %r11d
	cmovg	%r14d, %r11d
	movl	%r11d, 304(%rsp)
	testl	%r11d, %r11d
	jle	.L12
	movl	$1536, %r9d
	movl	%edx, 316(%rsp)
	movq	%rbp, %r15
	cmpl	%r9d, %eax
	movl	%r10d, 320(%rsp)
	cmovle	%eax, %r9d
	imulq	%rbp, %rbx
	movslq	%ecx, %rax
	movl	%esi, 184(%rsp)
	movq	%rax, 176(%rsp)
	leal	-8(%r11), %ecx
	movq	%r12, %rbp
	movl	%r9d, 232(%rsp)
	addq	%rbx, %rax
	movq	%rbx, %r9
	movq	240(%rsp), %rbx
	movl	%r8d, 324(%rsp)
	movl	%r14d, %r8d
	movq	%r13, %r14
	leaq	(%rbx,%rax,8), %rax
	movq	%rax, 272(%rsp)
	leal	-1(%r11), %eax
	andl	$-8, %eax
	subl	%eax, %ecx
	movl	%ecx, 156(%rsp)
.L27:
	movl	184(%rsp), %ebx
	movl	$256, %eax
	movq	%r9, 224(%rsp)
	movl	232(%rsp), %r10d
	movq	248(%rsp), %r12
	cmpl	%eax, %ebx
	cmovle	%ebx, %eax
	movq	176(%rsp), %rbx
	movl	%eax, %esi
	movq	208(%rsp), %rax
	leaq	(%rax,%r9,8), %rax
	movq	%rax, 80(%rsp)
	movq	168(%rsp), %rax
	leaq	(%rax,%rbx,8), %r13
	leal	-1(%rsi), %eax
	movq	%rdi, %rbx
	movq	%rbp, %rdi
	movl	%eax, 88(%rsp)
	movl	%esi, %eax
	movl	%esi, %ebp
	salq	$3, %rax
	movq	%rax, 256(%rsp)
	movq	272(%rsp), %rax
	movq	%rax, 120(%rsp)
	movl	%esi, %eax
	movq	%rbx, %rsi
	shrl	$2, %eax
	movl	%eax, %edx
	sall	$2, %eax
	salq	$5, %rdx
	movl	%eax, 76(%rsp)
	movq	%r13, %rax
	movq	%rdx, 112(%rsp)
.L26:
	movl	$6, %edx
	movq	120(%rsp), %rbx
	movq	224(%rsp), %rcx
	movl	%r8d, 336(%rsp)
	cmpl	%edx, %r10d
	movq	%rax, 328(%rsp)
	movl	304(%rsp), %r13d
	cmovle	%r10d, %edx
	cmpl	$5, %r10d
	movl	%r10d, 340(%rsp)
	setg	167(%rsp)
	movl	%edx, 152(%rsp)
	leaq	(%r12,%rbx), %rdx
	movq	208(%rsp), %rbx
	movq	%rdx, 264(%rsp)
	leaq	(%rbx,%rcx,8), %rbx
	movq	%r9, 344(%rsp)
	movq	%rbx, 216(%rsp)
	movq	80(%rsp), %rbx
	leaq	(%r12,%rbx), %rcx
	movq	%rcx, 144(%rsp)
	movq	256(%rsp), %rcx
	addq	%rcx, %rbx
	movq	%rbx, 128(%rsp)
	movq	176(%rsp), %rbx
	movq	%rbx, 136(%rsp)
	movl	%ebp, %ebx
	movq	%rax, %rbp
.L25:
	cmpl	$7, %r13d
	jle	.L32
	cmpb	$0, 167(%rsp)
	je	.L32
	movq	80(%rsp), %r11
	movq	%rbp, %rax
	vmovapd	%ymm4, %ymm2
	vmovapd	%ymm4, %ymm15
	movq	128(%rsp), %rcx
	vmovapd	%ymm4, %ymm14
	vmovapd	%ymm4, %ymm13
	vmovapd	%ymm4, %ymm12
	vmovapd	%ymm4, %ymm11
	vmovapd	%ymm4, %ymm10
	vmovapd	%ymm4, %ymm9
	movq	%r11, %r8
	vmovapd	%ymm4, %ymm8
	vmovapd	%ymm4, %ymm7
	vmovapd	%ymm4, %ymm6
	subq	%r11, %rcx
	subq	$8, %rcx
	movq	144(%rsp), %r9
	vmovapd	%ymm4, %ymm5
	shrq	$3, %rcx
	addq	$1, %rcx
	andl	$3, %ecx
	je	.L65
	cmpq	$1, %rcx
	je	.L52
	cmpq	$2, %rcx
	je	.L53
	vmovupd	0(%rbp), %ymm1
	vbroadcastsd	(%r11), %ymm3
	leaq	(%r11,%r14), %r10
	leaq	(%r9,%r14), %rcx
	vmovupd	32(%rbp), %ymm0
	leaq	0(%rbp,%r12), %rax
	leaq	8(%r11), %r8
	addq	$8, %r9
	vmovapd	%ymm1, %ymm5
	vmovapd	%ymm3, %ymm6
	vmovapd	%ymm1, %ymm7
	vfmadd132pd	%ymm3, %ymm4, %ymm5
	vbroadcastsd	-8(%r9), %ymm3
	vmovapd	%ymm1, %ymm9
	vmovapd	%ymm1, %ymm11
	vmovapd	%ymm1, %ymm13
	vfmadd132pd	%ymm0, %ymm4, %ymm6
	vfmadd132pd	%ymm3, %ymm4, %ymm7
	vfmadd132pd	%ymm0, %ymm4, %ymm3
	vmovapd	%ymm3, %ymm8
	vbroadcastsd	(%r10), %ymm3
	vfmadd132pd	%ymm3, %ymm4, %ymm9
	vfmadd132pd	%ymm0, %ymm4, %ymm3
	vmovapd	%ymm3, %ymm10
	vbroadcastsd	(%rcx), %ymm3
	vfmadd132pd	%ymm3, %ymm4, %ymm11
	vfmadd132pd	%ymm0, %ymm4, %ymm3
	vmovapd	%ymm3, %ymm12
	vbroadcastsd	(%r14,%r10), %ymm3
	vfmadd132pd	%ymm3, %ymm4, %ymm13
	vfmadd132pd	%ymm0, %ymm4, %ymm3
	vmovapd	%ymm3, %ymm14
	vbroadcastsd	(%r14,%rcx), %ymm3
	vfmadd132pd	%ymm3, %ymm4, %ymm1
	vfmadd231pd	%ymm3, %ymm0, %ymm2
	vmovapd	%ymm1, %ymm15
.L53:
	vmovupd	(%rax), %ymm1
	vmovupd	32(%rax), %ymm0
	leaq	(%r8,%r14), %r10
	leaq	(%r9,%r14), %rcx
	vbroadcastsd	(%r8), %ymm3
	addq	%r12, %rax
	addq	$8, %r8
	addq	$8, %r9
	vfmadd231pd	%ymm3, %ymm1, %ymm5
	vfmadd231pd	%ymm3, %ymm0, %ymm6
	vbroadcastsd	-8(%r9), %ymm3
	vfmadd231pd	%ymm3, %ymm1, %ymm7
	vfmadd231pd	%ymm3, %ymm0, %ymm8
	vbroadcastsd	(%r10), %ymm3
	vfmadd231pd	%ymm3, %ymm1, %ymm9
	vfmadd231pd	%ymm3, %ymm0, %ymm10
	vbroadcastsd	(%rcx), %ymm3
	vfmadd231pd	%ymm3, %ymm1, %ymm11
	vfmadd231pd	%ymm3, %ymm0, %ymm12
	vbroadcastsd	(%r14,%r10), %ymm3
	vfmadd231pd	%ymm3, %ymm1, %ymm13
	vfmadd231pd	%ymm3, %ymm0, %ymm14
	vbroadcastsd	(%r14,%rcx), %ymm3
	vfmadd231pd	%ymm3, %ymm1, %ymm15
	vfmadd231pd	%ymm3, %ymm0, %ymm2
.L52:
	vmovupd	(%rax), %ymm1
	vmovupd	32(%rax), %ymm0
	leaq	(%r8,%r14), %r10
	leaq	(%r9,%r14), %rcx
	vbroadcastsd	(%r8), %ymm3
	addq	%r12, %rax
	addq	$8, %r8
	addq	$8, %r9
	vfmadd231pd	%ymm3, %ymm1, %ymm5
	vfmadd231pd	%ymm3, %ymm0, %ymm6
	vbroadcastsd	-8(%r9), %ymm3
	vfmadd231pd	%ymm3, %ymm1, %ymm7
	vfmadd231pd	%ymm3, %ymm0, %ymm8
	vbroadcastsd	(%r10), %ymm3
	vfmadd231pd	%ymm3, %ymm1, %ymm9
	vfmadd231pd	%ymm3, %ymm0, %ymm10
	vbroadcastsd	(%rcx), %ymm3
	vfmadd231pd	%ymm3, %ymm1, %ymm11
	vfmadd231pd	%ymm3, %ymm0, %ymm12
	vbroadcastsd	(%r14,%r10), %ymm3
	vfmadd231pd	%ymm3, %ymm1, %ymm13
	vfmadd231pd	%ymm3, %ymm0, %ymm14
	vbroadcastsd	(%r14,%rcx), %ymm3
	vfmadd231pd	%ymm3, %ymm1, %ymm15
	vfmadd231pd	%ymm3, %ymm0, %ymm2
	cmpq	128(%rsp), %r8
	je	.L61
.L65:
	movl	%ebx, 48(%rsp)
.L16:
	vmovupd	(%rax), %ymm1
	vmovupd	32(%rax), %ymm0
	leaq	(%r8,%r14), %r10
	leaq	(%r9,%r14), %rcx
	vbroadcastsd	(%r8), %ymm3
	addq	%r12, %rax
	vfmadd231pd	%ymm3, %ymm1, %ymm5
	vfmadd231pd	%ymm3, %ymm0, %ymm6
	vbroadcastsd	(%r9), %ymm3
	vfmadd231pd	%ymm3, %ymm1, %ymm7
	vfmadd231pd	%ymm3, %ymm0, %ymm8
	vbroadcastsd	(%r10), %ymm3
	vfmadd231pd	%ymm3, %ymm1, %ymm9
	vfmadd231pd	%ymm3, %ymm0, %ymm10
	vbroadcastsd	(%rcx), %ymm3
	vfmadd231pd	%ymm3, %ymm1, %ymm11
	vfmadd231pd	%ymm3, %ymm0, %ymm12
	vbroadcastsd	(%r14,%r10), %ymm3
	leaq	8(%r8,%r14), %r10
	vfmadd231pd	%ymm3, %ymm1, %ymm13
	vfmadd231pd	%ymm3, %ymm0, %ymm14
	vbroadcastsd	(%r14,%rcx), %ymm3
	leaq	8(%r9,%r14), %rcx
	vfmadd231pd	%ymm3, %ymm1, %ymm15
	vfmadd231pd	%ymm3, %ymm0, %ymm2
	vmovupd	(%rax), %ymm1
	vmovupd	32(%rax), %ymm0
	vbroadcastsd	8(%r8), %ymm3
	addq	%r12, %rax
	vfmadd231pd	%ymm3, %ymm1, %ymm5
	vfmadd231pd	%ymm3, %ymm0, %ymm6
	vbroadcastsd	8(%r9), %ymm3
	vfmadd231pd	%ymm3, %ymm1, %ymm7
	vfmadd231pd	%ymm3, %ymm0, %ymm8
	vbroadcastsd	(%r10), %ymm3
	vfmadd231pd	%ymm3, %ymm1, %ymm9
	vfmadd231pd	%ymm3, %ymm0, %ymm10
	vbroadcastsd	(%rcx), %ymm3
	vfmadd231pd	%ymm3, %ymm1, %ymm11
	vfmadd231pd	%ymm3, %ymm0, %ymm12
	vbroadcastsd	(%r14,%r10), %ymm3
	leaq	16(%r8,%r14), %r10
	vfmadd231pd	%ymm3, %ymm1, %ymm13
	vfmadd231pd	%ymm3, %ymm0, %ymm14
	vbroadcastsd	(%r14,%rcx), %ymm3
	leaq	16(%r9,%r14), %rcx
	vfmadd231pd	%ymm3, %ymm1, %ymm15
	vfmadd231pd	%ymm3, %ymm0, %ymm2
	vmovupd	(%rax), %ymm1
	vmovupd	32(%rax), %ymm0
	vbroadcastsd	16(%r8), %ymm3
	addq	%r12, %rax
	vfmadd231pd	%ymm3, %ymm1, %ymm5
	vfmadd231pd	%ymm3, %ymm0, %ymm6
	vbroadcastsd	16(%r9), %ymm3
	vfmadd231pd	%ymm3, %ymm1, %ymm7
	vfmadd231pd	%ymm3, %ymm0, %ymm8
	vbroadcastsd	(%r10), %ymm3
	vfmadd231pd	%ymm3, %ymm1, %ymm9
	vfmadd231pd	%ymm3, %ymm0, %ymm10
	vbroadcastsd	(%rcx), %ymm3
	vfmadd231pd	%ymm3, %ymm1, %ymm11
	vfmadd231pd	%ymm3, %ymm0, %ymm12
	vbroadcastsd	(%r14,%r10), %ymm3
	leaq	24(%r8,%r14), %r10
	addq	$32, %r8
	vfmadd231pd	%ymm3, %ymm1, %ymm13
	vfmadd231pd	%ymm3, %ymm0, %ymm14
	vbroadcastsd	(%r14,%rcx), %ymm3
	leaq	24(%r9,%r14), %rcx
	addq	$32, %r9
	vfmadd231pd	%ymm3, %ymm1, %ymm15
	vfmadd231pd	%ymm3, %ymm0, %ymm2
	vmovupd	(%rax), %ymm1
	vmovupd	32(%rax), %ymm0
	vbroadcastsd	-8(%r8), %ymm3
	addq	%r12, %rax
	vfmadd231pd	%ymm3, %ymm1, %ymm5
	vfmadd231pd	%ymm3, %ymm0, %ymm6
	vbroadcastsd	-8(%r9), %ymm3
	vfmadd231pd	%ymm3, %ymm1, %ymm7
	vfmadd231pd	%ymm3, %ymm0, %ymm8
	vbroadcastsd	(%r10), %ymm3
	vfmadd231pd	%ymm3, %ymm1, %ymm9
	vfmadd231pd	%ymm3, %ymm0, %ymm10
	vbroadcastsd	(%rcx), %ymm3
	vfmadd231pd	%ymm3, %ymm1, %ymm11
	vfmadd231pd	%ymm3, %ymm0, %ymm12
	vbroadcastsd	(%r14,%r10), %ymm3
	vfmadd231pd	%ymm3, %ymm1, %ymm13
	vfmadd231pd	%ymm3, %ymm0, %ymm14
	vbroadcastsd	(%r14,%rcx), %ymm3
	vfmadd231pd	%ymm3, %ymm1, %ymm15
	vfmadd231pd	%ymm3, %ymm0, %ymm2
	cmpq	128(%rsp), %r8
	jne	.L16
	movl	48(%rsp), %ebx
.L61:
	movq	120(%rsp), %rax
	vaddpd	(%rax), %ymm5, %ymm5
	vaddpd	32(%rax), %ymm6, %ymm6
	vmovupd	%ymm5, (%rax)
	vmovupd	%ymm6, 32(%rax)
	vaddpd	(%rdx), %ymm7, %ymm7
	vaddpd	32(%rdx), %ymm8, %ymm8
	vmovupd	%ymm7, (%rdx)
	vmovupd	%ymm8, 32(%rdx)
	vaddpd	(%rdx,%r15,8), %ymm9, %ymm9
	vaddpd	32(%rdx,%r15,8), %ymm10, %ymm10
	vmovupd	%ymm9, (%rdx,%r15,8)
	vmovupd	%ymm10, 32(%rdx,%r15,8)
	vaddpd	(%rdx,%r14), %ymm11, %ymm11
	vaddpd	32(%r14,%rdx), %ymm12, %ymm12
	vmovupd	%ymm11, (%rdx,%r14)
	vmovupd	%ymm12, 32(%rdx,%r14)
	vaddpd	(%rdx,%rsi), %ymm13, %ymm13
	vaddpd	32(%rdx,%rsi), %ymm14, %ymm14
	vmovupd	%ymm13, (%rdx,%rsi)
	vmovupd	%ymm14, 32(%rdx,%rsi)
	vaddpd	(%rdx,%rdi), %ymm15, %ymm15
	vaddpd	32(%rdi,%rdx), %ymm2, %ymm2
	vmovupd	%ymm15, (%rdx,%rdi)
	vmovupd	%ymm2, 32(%rdx,%rdi)
.L17:
	addq	$64, 120(%rsp)
	subl	$8, %r13d
	addq	$64, %rdx
	addq	$64, %rbp
	addq	$8, 136(%rsp)
	cmpl	156(%rsp), %r13d
	jne	.L25
	movq	288(%rsp), %rdx
	movl	%ebx, %ebp
	movq	144(%rsp), %rbx
	movl	340(%rsp), %r10d
	movl	336(%rsp), %r8d
	addq	%rdx, %rbx
	movq	328(%rsp), %rax
	movq	344(%rsp), %r9
	movq	%rbx, 80(%rsp)
	movq	264(%rsp), %rbx
	addq	%rdx, %rbx
	movq	296(%rsp), %rdx
	addq	%rdx, 224(%rsp)
	movl	$6, %edx
	movq	%rbx, 120(%rsp)
	movl	232(%rsp), %ebx
	subl	%r10d, %edx
	addl	%ebx, %edx
	cmpl	%edx, %ebx
	jle	.L68
	subl	$6, %r10d
	jmp	.L26
.L32:
	movq	136(%rsp), %r11
	movq	168(%rsp), %rcx
	movl	$8, %eax
	movl	%r13d, 200(%rsp)
	cmpl	%eax, %r13d
	movq	%rdx, 192(%rsp)
	movq	120(%rsp), %r10
	movl	$0, %r8d
	leaq	(%rcx,%r11,8), %rcx
	cmovle	%r13d, %eax
	movl	$0, %r11d
	movq	%rcx, 104(%rsp)
	movq	216(%rsp), %rcx
	movq	%rax, 64(%rsp)
	movq	%rcx, 56(%rsp)
	.p2align 4
	.p2align 3
.L15:
	movq	112(%rsp), %rax
	addq	56(%rsp), %rax
	movl	%r8d, 92(%rsp)
	xorl	%edx, %edx
	movq	%r12, 96(%rsp)
	movq	104(%rsp), %r9
	movq	%rax, 48(%rsp)
	.p2align 4
	.p2align 3
.L24:
	vmovsd	(%r10,%rdx,8), %xmm1
	cmpl	$2, 88(%rsp)
	jbe	.L29
	movq	48(%rsp), %rax
.L22:
	movq	56(%rsp), %r8
	movq	%r9, %rcx
	.p2align 4
	.p2align 3
.L19:
	vmovsd	(%rcx,%r14), %xmm2
	vmovsd	(%rcx), %xmm0
	vmovhpd	(%rcx,%rsi), %xmm2, %xmm2
	vmovhpd	(%rcx,%r15,8), %xmm0, %xmm0
	vinsertf128	$0x1, %xmm2, %ymm0, %ymm0
	addq	$32, %r8
	addq	%rdi, %rcx
	vmulpd	-32(%r8), %ymm0, %ymm0
	vaddsd	%xmm0, %xmm1, %xmm1
	vunpckhpd	%xmm0, %xmm0, %xmm3
	vextractf128	$0x1, %ymm0, %xmm0
	vaddsd	%xmm1, %xmm3, %xmm3
	vaddsd	%xmm3, %xmm0, %xmm1
	vunpckhpd	%xmm0, %xmm0, %xmm0
	vaddsd	%xmm0, %xmm1, %xmm1
	cmpq	%rax, %r8
	jne	.L19
	movl	76(%rsp), %ecx
	cmpl	%ebx, %ecx
	je	.L20
	movq	%rax, 48(%rsp)
.L18:
	movl	%ecx, %r8d
	movq	%r15, %r12
	imulq	%r8, %r12
	addq	%r11, %r8
	leaq	(%r12,%rdx), %r13
	vmovsd	0(%rbp,%r13,8), %xmm0
	movq	80(%rsp), %r13
	vmulsd	0(%r13,%r8,8), %xmm0, %xmm0
	leal	1(%rcx), %r8d
	vaddsd	%xmm1, %xmm0, %xmm0
	cmpl	%r8d, %ebx
	jle	.L23
	addq	%r11, %r8
	addq	%r15, %r12
	addl	$2, %ecx
	vmovsd	0(%r13,%r8,8), %xmm1
	leaq	(%r12,%rdx), %r8
	vmulsd	0(%rbp,%r8,8), %xmm1, %xmm1
	vaddsd	%xmm1, %xmm0, %xmm0
	cmpl	%ecx, %ebx
	jle	.L23
	leaq	(%r15,%rdx), %r8
	addq	%r11, %rcx
	addq	%r12, %r8
	vmovsd	0(%rbp,%r8,8), %xmm1
	vmulsd	0(%r13,%rcx,8), %xmm1, %xmm1
	vaddsd	%xmm1, %xmm0, %xmm0
.L23:
	vmovsd	%xmm0, (%r10,%rdx,8)
	addq	$8, %r9
	addq	$1, %rdx
	cmpq	64(%rsp), %rdx
	jne	.L24
.L63:
	movq	96(%rsp), %r12
	movl	92(%rsp), %r8d
	addq	%r15, %r11
	addq	%r12, 56(%rsp)
	addl	$1, %r8d
	addq	%r12, %r10
	cmpl	%r8d, 152(%rsp)
	jne	.L15
	movl	200(%rsp), %r13d
	movq	192(%rsp), %rdx
	jmp	.L17
	.p2align 4,,10
	.p2align 3
.L20:
	vmovsd	%xmm1, (%r10,%rdx,8)
	addq	$1, %rdx
	cmpq	64(%rsp), %rdx
	je	.L63
	vmovsd	(%r10,%rdx,8), %xmm1
	addq	$8, %r9
	jmp	.L22
	.p2align 4,,10
	.p2align 3
.L29:
	xorl	%ecx, %ecx
	jmp	.L18
.L68:
	subl	$256, 184(%rsp)
	movq	280(%rsp), %rdx
	movq	%rdi, %rbp
	addq	$256, %r9
	addq	%rdx, 176(%rsp)
	movl	184(%rsp), %eax
	movq	%rsi, %rdi
	cmpl	308(%rsp), %eax
	jne	.L27
	movq	%r14, %r13
	movl	316(%rsp), %edx
	movl	%r8d, %r14d
	movq	%rbp, %r12
	movl	320(%rsp), %r10d
	movl	324(%rsp), %r8d
	movq	%r15, %rbp
.L12:
	addl	$1, 188(%rsp)
	cmpl	188(%rsp), %r8d
	jle	.L69
	addl	$1, %edx
	cmpl	%edx, 204(%rsp)
	jg	.L6
	addl	$1, %r10d
	xorl	%edx, %edx
	leal	(%r10,%r10), %eax
	movl	%eax, 236(%rsp)
	jmp	.L6
.L69:
	movq	%rdi, %rsi
	vzeroupper
.L5:
	leaq	364(%rsp), %rdx
	leaq	360(%rsp), %rcx
	call	GOMP_loop_nonmonotonic_dynamic_next
	vpxor	%xmm4, %xmm4, %xmm4
	testb	%al, %al
	jne	.L9
.L10:
	call	GOMP_loop_end_nowait
	nop
	vmovups	368(%rsp), %xmm6
	vmovups	384(%rsp), %xmm7
	vmovups	400(%rsp), %xmm8
	vmovups	416(%rsp), %xmm9
	vmovups	432(%rsp), %xmm10
	vmovups	448(%rsp), %xmm11
	vmovups	464(%rsp), %xmm12
	vmovups	480(%rsp), %xmm13
	vmovups	496(%rsp), %xmm14
	vmovups	512(%rsp), %xmm15
	addq	$536, %rsp
	popq	%rbx
	popq	%rsi
	popq	%rdi
	popq	%rbp
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	ret
.L31:
	xorl	%edx, %edx
	jmp	.L28
	.seh_endproc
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
	subq	$88, %rsp
	.seh_stackalloc	88
	.seh_endprologue
	movl	%ecx, %ebx
	movq	%r8, %rdi
	movq	%rdx, %rsi
	movq	%r9, %rbp
	call	omp_get_max_threads
	movl	%eax, %r8d
	leal	1535(%rbx), %eax
	movslq	%eax, %rcx
	sarl	$31, %eax
	imulq	$715827883, %rcx, %rcx
	sarq	$40, %rcx
	subl	%eax, %ecx
	cmpl	$1, %r8d
	jle	.L73
	leal	71(%rbx), %edx
	addl	%r8d, %r8d
	movslq	%edx, %rax
	sarl	$31, %edx
	imulq	$954437177, %rax, %rax
	sarq	$36, %rax
	subl	%edx, %eax
	imull	%ecx, %eax
	cmpl	%r8d, %eax
	jl	.L74
.L73:
	movl	$72, %r10d
.L72:
	leal	-1(%r10,%rbx), %eax
	movl	%ecx, 60(%rsp)
	xorl	%r9d, %r9d
	xorl	%r8d, %r8d
	cltd
	leaq	dgemm._omp_fn.0(%rip), %rcx
	movl	%r10d, 64(%rsp)
	idivl	%r10d
	movq	%rbp, 48(%rsp)
	movq	%rdi, 40(%rsp)
	movq	%rsi, 32(%rsp)
	movl	%ebx, 56(%rsp)
	leaq	32(%rsp), %rdx
	movl	%eax, 68(%rsp)
	call	GOMP_parallel
	nop
	addq	$88, %rsp
	popq	%rbx
	popq	%rsi
	popq	%rdi
	popq	%rbp
	ret
	.p2align 4,,10
	.p2align 3
.L74:
	movl	%ebx, %eax
	imull	%ecx, %eax
	leal	-1(%r8,%rax), %eax
	cltd
	idivl	%r8d
	leal	14(%rax), %r10d
	addl	$7, %eax
	cmovns	%eax, %r10d
	movl	$72, %eax
	andl	$-8, %r10d
	cmpl	%eax, %r10d
	cmovg	%eax, %r10d
	jmp	.L72
	.seh_endproc
	.ident	"GCC: (Rev3, Built by MSYS2 project) 16.2.0"
	.def	GOMP_loop_nonmonotonic_dynamic_start;	.scl	2;	.type	32;	.endef
	.def	GOMP_loop_nonmonotonic_dynamic_next;	.scl	2;	.type	32;	.endef
	.def	GOMP_loop_end_nowait;	.scl	2;	.type	32;	.endef
	.def	omp_get_max_threads;	.scl	2;	.type	32;	.endef
	.def	GOMP_parallel;	.scl	2;	.type	32;	.endef
