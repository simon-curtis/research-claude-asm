	.att_syntax
	.text
	.globl	render_frame                    # -- Begin function render_frame
	.type	render_frame,@function
render_frame:                           # @render_frame
# %bb.0:
	xorl	%eax, %eax
	movabsq	$2169659827342417436, %rcx      # imm = 0x1E1C2E1E1C2E1E1C
	.p2align	4
.LBB0_1:                                # =>This Inner Loop Header: Depth=1
	movq	%rcx, (%rsi,%rax)
	movl	$773725230, 8(%rsi,%rax)        # imm = 0x2E1E1C2E
	addq	$12, %rax
	cmpq	$768000, %rax                   # imm = 0xBB800
	jne	.LBB0_1
# %bb.2:
	pushq	%rbp
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbx
	subq	$40, %rsp
	movl	(%rdi), %edx
	movl	4(%rdi), %eax
	movq	%rdx, -48(%rsp)                 # 8-byte Spill
	decl	%edx
	leal	-1(%rax), %ecx
	movq	%rcx, -40(%rsp)                 # 8-byte Spill
                                        # kill: def $ecx killed $ecx killed $rcx
	movl	%edx, -72(%rsp)                 # 4-byte Spill
	addl	%edx, %ecx
	js	.LBB0_23
# %bb.3:
	movl	$1, %edx
	subl	%eax, %edx
	movq	-48(%rsp), %rcx                 # 8-byte Reload
	addl	%eax, %ecx
	decl	%ecx
	movq	%rcx, -16(%rsp)                 # 8-byte Spill
	leal	-8(,%rax,8), %eax
	movl	%eax, -112(%rsp)                # 4-byte Spill
	movl	%edx, %eax
	movl	$24, -116(%rsp)                 # 4-byte Folded Spill
	xorl	%edx, %edx
	movq	%rdi, -80(%rsp)                 # 8-byte Spill
	jmp	.LBB0_4
	.p2align	4
.LBB0_22:                               #   in Loop: Header=BB0_4 Depth=1
	incq	%rdx
	movl	-108(%rsp), %eax                # 4-byte Reload
	incl	%eax
	addl	$-8, -112(%rsp)                 # 4-byte Folded Spill
	addl	$4, -116(%rsp)                  # 4-byte Folded Spill
	cmpq	-16(%rsp), %rdx                 # 8-byte Folded Reload
	je	.LBB0_23
.LBB0_4:                                # =>This Loop Header: Depth=1
                                        #     Child Loop BB0_6 Depth 2
                                        #       Child Loop BB0_73 Depth 3
                                        #         Child Loop BB0_74 Depth 4
                                        #       Child Loop BB0_9 Depth 3
                                        #         Child Loop BB0_10 Depth 4
                                        #       Child Loop BB0_59 Depth 3
                                        #         Child Loop BB0_60 Depth 4
                                        #       Child Loop BB0_88 Depth 3
                                        #         Child Loop BB0_168 Depth 4
                                        #       Child Loop BB0_92 Depth 3
                                        #         Child Loop BB0_93 Depth 4
                                        #       Child Loop BB0_106 Depth 3
	testl	%eax, %eax
	movl	$0, %r9d
	movl	%eax, -108(%rsp)                # 4-byte Spill
	cmovgl	%eax, %r9d
	movl	%edx, %ecx
	subl	-40(%rsp), %ecx                 # 4-byte Folded Reload
	testl	%ecx, %ecx
	movl	$0, %eax
	cmovlel	%eax, %ecx
	movl	-72(%rsp), %eax                 # 4-byte Reload
	cmpl	%eax, %edx
	cmovll	%edx, %eax
	cmpl	%eax, %ecx
	jg	.LBB0_22
# %bb.5:                                #   in Loop: Header=BB0_4 Depth=1
	shll	$4, %r9d
	addl	-112(%rsp), %r9d                # 4-byte Folded Reload
	movl	-108(%rsp), %ecx                # 4-byte Reload
	testl	%ecx, %ecx
	movl	$0, %r8d
	cmovgl	%ecx, %r8d
	movl	%eax, %eax
	movq	%rax, -8(%rsp)                  # 8-byte Spill
	leal	24(,%rdx,4), %eax
	movl	%eax, -68(%rsp)                 # 4-byte Spill
	movq	%rdx, (%rsp)                    # 8-byte Spill
	jmp	.LBB0_6
	.p2align	4
.LBB0_157:                              #   in Loop: Header=BB0_6 Depth=2
	movq	-88(%rsp), %r9                  # 8-byte Reload
	addl	$16, %r9d
	movq	-24(%rsp), %rax                 # 8-byte Reload
	cmpq	-8(%rsp), %rax                  # 8-byte Folded Reload
	leaq	1(%rax), %r8
	movq	(%rsp), %rdx                    # 8-byte Reload
	jae	.LBB0_22
.LBB0_6:                                #   Parent Loop BB0_4 Depth=1
                                        # =>  This Loop Header: Depth=2
                                        #       Child Loop BB0_73 Depth 3
                                        #         Child Loop BB0_74 Depth 4
                                        #       Child Loop BB0_9 Depth 3
                                        #         Child Loop BB0_10 Depth 4
                                        #       Child Loop BB0_59 Depth 3
                                        #         Child Loop BB0_60 Depth 4
                                        #       Child Loop BB0_88 Depth 3
                                        #         Child Loop BB0_168 Depth 4
                                        #       Child Loop BB0_92 Depth 3
                                        #         Child Loop BB0_93 Depth 4
                                        #       Child Loop BB0_106 Depth 3
	movslq	%r9d, %r9
	movl	%edx, %ebp
	subl	%r8d, %ebp
	movl	%edx, %eax
	subl	%r8d, %eax
	movslq	8(%rdi), %r10
	movl	12(%rdi), %r11d
	movl	-68(%rsp), %ecx                 # 4-byte Reload
	subl	%r11d, %ecx
	movslq	%ecx, %r14
	imull	-48(%rsp), %eax                 # 4-byte Folded Reload
	cltq
	addq	%r8, %rax
	movq	%rax, 8(%rsp)                   # 8-byte Spill
	movzbl	288(%rdi,%rax), %r12d
	cmpl	$46, %r12d
	movq	%r9, -88(%rsp)                  # 8-byte Spill
	movq	%r14, -104(%rsp)                # 8-byte Spill
	movq	%r10, -32(%rsp)                 # 8-byte Spill
	movq	%r8, -24(%rsp)                  # 8-byte Spill
	movl	%r11d, -64(%rsp)                # 4-byte Spill
	je	.LBB0_58
# %bb.7:                                #   in Loop: Header=BB0_6 Depth=2
	movq	%r9, %rax
	subq	%r10, %rax
	cmpl	$42, %r12d
	jne	.LBB0_72
# %bb.8:                                #   in Loop: Header=BB0_6 Depth=2
	movl	-116(%rsp), %ecx                # 4-byte Reload
	subl	%r11d, %ecx
	movslq	%ecx, %rcx
	leaq	(%rcx,%rcx,4), %rcx
	shlq	$7, %rcx
	addq	%r9, %rcx
	subq	%r10, %rcx
	xorl	%edx, %edx
	jmp	.LBB0_9
	.p2align	4
.LBB0_21:                               #   in Loop: Header=BB0_9 Depth=3
	incq	%rdx
	addq	$640, %rcx                      # imm = 0x280
	cmpq	$8, %rdx
	je	.LBB0_86
.LBB0_9:                                #   Parent Loop BB0_4 Depth=1
                                        #     Parent Loop BB0_6 Depth=2
                                        # =>    This Loop Header: Depth=3
                                        #         Child Loop BB0_10 Depth 4
	leaq	LEN(%rip), %rdi
	movl	(%rdi,%rdx,4), %r8d
	leaq	START(%rip), %rdi
	movslq	(%rdi,%rdx,4), %r9
	leaq	(%rdx,%r14), %rdi
	cmpl	$2, %r8d
	movl	$1, %r10d
	cmovll	%r10d, %r8d
	movl	%r8d, %r11d
	andl	$2147483646, %r11d              # imm = 0x7FFFFFFE
	leaq	(%rax,%r9), %r10
	addq	%rcx, %r9
	leaq	(%r9,%r9,2), %r9
	leaq	2(%rsi), %rbx
	addq	%rbx, %r9
	jmp	.LBB0_10
	.p2align	4
.LBB0_16:                               #   in Loop: Header=BB0_10 Depth=4
	addq	$2, %r10
	addq	$6, %r9
	addq	$-2, %r11
	je	.LBB0_17
.LBB0_10:                               #   Parent Loop BB0_4 Depth=1
                                        #     Parent Loop BB0_6 Depth=2
                                        #       Parent Loop BB0_9 Depth=3
                                        # =>      This Inner Loop Header: Depth=4
	cmpq	$399, %rdi                      # imm = 0x18F
	ja	.LBB0_13
# %bb.11:                               #   in Loop: Header=BB0_10 Depth=4
	cmpq	$639, %r10                      # imm = 0x27F
	ja	.LBB0_13
# %bb.12:                               #   in Loop: Header=BB0_10 Depth=4
	movw	$23766, -2(%r9)                 # imm = 0x5CD6
	movb	$62, (%r9)
.LBB0_13:                               #   in Loop: Header=BB0_10 Depth=4
	cmpq	$399, %rdi                      # imm = 0x18F
	ja	.LBB0_16
# %bb.14:                               #   in Loop: Header=BB0_10 Depth=4
	leaq	1(%r10), %rbx
	cmpq	$639, %rbx                      # imm = 0x27F
	ja	.LBB0_16
# %bb.15:                               #   in Loop: Header=BB0_10 Depth=4
	movw	$23766, 1(%r9)                  # imm = 0x5CD6
	movb	$62, 3(%r9)
	jmp	.LBB0_16
	.p2align	4
.LBB0_17:                               #   in Loop: Header=BB0_9 Depth=3
	testb	$1, %r8b
	je	.LBB0_21
# %bb.18:                               #   in Loop: Header=BB0_9 Depth=3
	cmpq	$399, %rdi                      # imm = 0x18F
	ja	.LBB0_21
# %bb.19:                               #   in Loop: Header=BB0_9 Depth=3
	cmpq	$639, %r10                      # imm = 0x27F
	ja	.LBB0_21
# %bb.20:                               #   in Loop: Header=BB0_9 Depth=3
	movw	$23766, -2(%r9)                 # imm = 0x5CD6
	movb	$62, (%r9)
	jmp	.LBB0_21
	.p2align	4
.LBB0_58:                               #   in Loop: Header=BB0_6 Depth=2
	movl	%r8d, %eax
	shrl	%eax
	movl	%ebp, %ecx
	shrl	%ecx
	addl	%eax, %ecx
	testb	$1, %cl
	movl	$4358210, %eax                  # imm = 0x428042
	movl	$4754506, %ecx                  # imm = 0x488C4A
	cmovel	%ecx, %eax
	movl	%eax, %ecx
	shrl	$16, %ecx
	movl	%eax, %edx
	shrl	$8, %edx
	movq	%r9, %rdi
	subq	%r10, %rdi
	movl	-116(%rsp), %r8d                # 4-byte Reload
	subl	%r11d, %r8d
	movslq	%r8d, %r8
	leaq	(%r8,%r8,4), %r8
	shlq	$7, %r8
	addq	%r9, %r8
	subq	%r10, %r8
	xorl	%r9d, %r9d
	jmp	.LBB0_59
	.p2align	4
.LBB0_71:                               #   in Loop: Header=BB0_59 Depth=3
	incq	%r9
	addq	$640, %r8                       # imm = 0x280
	cmpq	$8, %r9
	movq	-104(%rsp), %r14                # 8-byte Reload
	je	.LBB0_86
.LBB0_59:                               #   Parent Loop BB0_4 Depth=1
                                        #     Parent Loop BB0_6 Depth=2
                                        # =>    This Loop Header: Depth=3
                                        #         Child Loop BB0_60 Depth 4
	leaq	LEN(%rip), %r10
	movl	(%r10,%r9,4), %r11d
	leaq	START(%rip), %r10
	movslq	(%r10,%r9,4), %rbx
	leaq	(%r9,%r14), %r10
	cmpl	$2, %r11d
	movl	$1, %r14d
	cmovll	%r14d, %r11d
	movl	%r11d, %r15d
	andl	$2147483646, %r15d              # imm = 0x7FFFFFFE
	leaq	(%rdi,%rbx), %r14
	addq	%r8, %rbx
	leaq	(%rbx,%rbx,2), %rbx
	leaq	2(%rsi), %r13
	addq	%r13, %rbx
	jmp	.LBB0_60
	.p2align	4
.LBB0_66:                               #   in Loop: Header=BB0_60 Depth=4
	addq	$2, %r14
	addq	$6, %rbx
	addq	$-2, %r15
	je	.LBB0_67
.LBB0_60:                               #   Parent Loop BB0_4 Depth=1
                                        #     Parent Loop BB0_6 Depth=2
                                        #       Parent Loop BB0_59 Depth=3
                                        # =>      This Inner Loop Header: Depth=4
	cmpq	$399, %r10                      # imm = 0x18F
	ja	.LBB0_63
# %bb.61:                               #   in Loop: Header=BB0_60 Depth=4
	cmpq	$639, %r14                      # imm = 0x27F
	ja	.LBB0_63
# %bb.62:                               #   in Loop: Header=BB0_60 Depth=4
	movb	%al, -2(%rbx)
	movb	%dl, -1(%rbx)
	movb	%cl, (%rbx)
.LBB0_63:                               #   in Loop: Header=BB0_60 Depth=4
	cmpq	$399, %r10                      # imm = 0x18F
	ja	.LBB0_66
# %bb.64:                               #   in Loop: Header=BB0_60 Depth=4
	leaq	1(%r14), %r13
	cmpq	$639, %r13                      # imm = 0x27F
	ja	.LBB0_66
# %bb.65:                               #   in Loop: Header=BB0_60 Depth=4
	movb	%al, 1(%rbx)
	movb	%dl, 2(%rbx)
	movb	%cl, 3(%rbx)
	jmp	.LBB0_66
	.p2align	4
.LBB0_67:                               #   in Loop: Header=BB0_59 Depth=3
	testb	$1, %r11b
	je	.LBB0_71
# %bb.68:                               #   in Loop: Header=BB0_59 Depth=3
	cmpq	$399, %r10                      # imm = 0x18F
	ja	.LBB0_71
# %bb.69:                               #   in Loop: Header=BB0_59 Depth=3
	cmpq	$639, %r14                      # imm = 0x27F
	ja	.LBB0_71
# %bb.70:                               #   in Loop: Header=BB0_59 Depth=3
	movb	%al, -2(%rbx)
	movb	%dl, -1(%rbx)
	movb	%cl, (%rbx)
	jmp	.LBB0_71
	.p2align	4
.LBB0_72:                               #   in Loop: Header=BB0_6 Depth=2
	movl	-116(%rsp), %ecx                # 4-byte Reload
	subl	%r11d, %ecx
	movslq	%ecx, %rcx
	leaq	(%rcx,%rcx,4), %rcx
	shlq	$7, %rcx
	addq	%r9, %rcx
	subq	%r10, %rcx
	xorl	%edx, %edx
	jmp	.LBB0_73
	.p2align	4
.LBB0_85:                               #   in Loop: Header=BB0_73 Depth=3
	incq	%rdx
	addq	$640, %rcx                      # imm = 0x280
	cmpq	$8, %rdx
	je	.LBB0_86
.LBB0_73:                               #   Parent Loop BB0_4 Depth=1
                                        #     Parent Loop BB0_6 Depth=2
                                        # =>    This Loop Header: Depth=3
                                        #         Child Loop BB0_74 Depth 4
	leaq	LEN(%rip), %rdi
	movl	(%rdi,%rdx,4), %r8d
	leaq	START(%rip), %rdi
	movslq	(%rdi,%rdx,4), %r9
	leaq	(%rdx,%r14), %rdi
	cmpl	$2, %r8d
	movl	$1, %r10d
	cmovll	%r10d, %r8d
	movl	%r8d, %r11d
	andl	$2147483646, %r11d              # imm = 0x7FFFFFFE
	leaq	(%rax,%r9), %r10
	addq	%rcx, %r9
	leaq	(%r9,%r9,2), %r9
	leaq	2(%rsi), %rbx
	addq	%rbx, %r9
	jmp	.LBB0_74
	.p2align	4
.LBB0_80:                               #   in Loop: Header=BB0_74 Depth=4
	addq	$2, %r10
	addq	$6, %r9
	addq	$-2, %r11
	je	.LBB0_81
.LBB0_74:                               #   Parent Loop BB0_4 Depth=1
                                        #     Parent Loop BB0_6 Depth=2
                                        #       Parent Loop BB0_73 Depth=3
                                        # =>      This Inner Loop Header: Depth=4
	cmpq	$399, %rdi                      # imm = 0x18F
	ja	.LBB0_77
# %bb.75:                               #   in Loop: Header=BB0_74 Depth=4
	cmpq	$639, %r10                      # imm = 0x27F
	ja	.LBB0_77
# %bb.76:                               #   in Loop: Header=BB0_74 Depth=4
	movw	$-23376, -2(%r9)                # imm = 0xA4B0
	movb	$-116, (%r9)
.LBB0_77:                               #   in Loop: Header=BB0_74 Depth=4
	cmpq	$399, %rdi                      # imm = 0x18F
	ja	.LBB0_80
# %bb.78:                               #   in Loop: Header=BB0_74 Depth=4
	leaq	1(%r10), %rbx
	cmpq	$639, %rbx                      # imm = 0x27F
	ja	.LBB0_80
# %bb.79:                               #   in Loop: Header=BB0_74 Depth=4
	movw	$-23376, 1(%r9)                 # imm = 0xA4B0
	movb	$-116, 3(%r9)
	jmp	.LBB0_80
	.p2align	4
.LBB0_81:                               #   in Loop: Header=BB0_73 Depth=3
	testb	$1, %r8b
	je	.LBB0_85
# %bb.82:                               #   in Loop: Header=BB0_73 Depth=3
	cmpq	$399, %rdi                      # imm = 0x18F
	ja	.LBB0_85
# %bb.83:                               #   in Loop: Header=BB0_73 Depth=3
	cmpq	$639, %r10                      # imm = 0x27F
	ja	.LBB0_85
# %bb.84:                               #   in Loop: Header=BB0_73 Depth=3
	movw	$-23376, -2(%r9)                # imm = 0xA4B0
	movb	$-116, (%r9)
	jmp	.LBB0_85
	.p2align	4
.LBB0_86:                               #   in Loop: Header=BB0_6 Depth=2
	movq	-40(%rsp), %rax                 # 8-byte Reload
	movq	-24(%rsp), %rcx                 # 8-byte Reload
	addl	%ecx, %eax
	subl	%ebp, %eax
	shll	$3, %eax
	cltq
	movq	-32(%rsp), %rdx                 # 8-byte Reload
	subq	%rdx, %rax
	movq	%rax, -96(%rsp)                 # 8-byte Spill
	addb	$-65, %r12b
	cmpb	$7, %r12b
	ja	.LBB0_105
# %bb.87:                               #   in Loop: Header=BB0_6 Depth=2
	movq	-88(%rsp), %rax                 # 8-byte Reload
	leaq	(%rax,%rax,2), %r10
	movzbl	%r12b, %eax
	movq	-80(%rsp), %rcx                 # 8-byte Reload
	movzbl	24(%rcx,%rax), %eax
	leaq	(%rax,%rax,2), %rax
	leaq	RIDE(%rip), %rcx
	movzbl	(%rcx,%rax), %r12d
	movzbl	1(%rcx,%rax), %r14d
	movzbl	2(%rcx,%rax), %r11d
	leal	(%r12,%r12,2), %eax
	leal	(%r14,%r14,2), %ecx
	leal	(%r11,%r11,2), %edi
	movl	%r12d, %r8d
	shrb	%r8b
	movb	%r8b, -117(%rsp)                # 1-byte Spill
	movl	%r14d, %r8d
	shrb	%r8b
	movb	%r8b, -118(%rsp)                # 1-byte Spill
	movl	%r11d, %r8d
	shrb	%r8b
	movb	%r8b, -119(%rsp)                # 1-byte Spill
	shrl	$2, %eax
	movl	%eax, -52(%rsp)                 # 4-byte Spill
	shrl	$2, %ecx
	movl	%ecx, -56(%rsp)                 # 4-byte Spill
	shrl	$2, %edi
	movl	%edi, -60(%rsp)                 # 4-byte Spill
	movl	-116(%rsp), %eax                # 4-byte Reload
	subl	-64(%rsp), %eax                 # 4-byte Folded Reload
	movslq	%eax, %r15
	leaq	(%rdx,%rdx,2), %rax
	subq	%rax, %r10
	leaq	1920(%rsi), %rax
	addq	%rax, %r10
	xorl	%eax, %eax
	jmp	.LBB0_88
	.p2align	4
.LBB0_175:                              #   in Loop: Header=BB0_88 Depth=3
	incq	%rax
	addq	$3, %r10
	cmpq	$16, %rax
	je	.LBB0_91
.LBB0_88:                               #   Parent Loop BB0_4 Depth=1
                                        #     Parent Loop BB0_6 Depth=2
                                        # =>    This Loop Header: Depth=3
                                        #         Child Loop BB0_168 Depth 4
	cmpq	$6, %rax
	jae	.LBB0_89
# %bb.158:                              #   in Loop: Header=BB0_88 Depth=3
	movl	$1, %ebx
	cmpq	$4, %rax
	jae	.LBB0_162
# %bb.159:                              #   in Loop: Header=BB0_88 Depth=3
	cmpq	$2, %rax
	movl	$0, %ebx
	adcq	$2, %rbx
	jmp	.LBB0_162
	.p2align	4
.LBB0_89:                               #   in Loop: Header=BB0_88 Depth=3
	cmpq	$10, %rax
	jae	.LBB0_160
# %bb.90:                               #   in Loop: Header=BB0_88 Depth=3
	xorl	%ebx, %ebx
	jmp	.LBB0_162
	.p2align	4
.LBB0_160:                              #   in Loop: Header=BB0_88 Depth=3
	movl	$1, %ebx
	cmpq	$12, %rax
	jb	.LBB0_162
# %bb.161:                              #   in Loop: Header=BB0_88 Depth=3
	cmpq	$14, %rax
	movl	$3, %ebx
	sbbq	$0, %rbx
	.p2align	4
.LBB0_162:                              #   in Loop: Header=BB0_88 Depth=3
	cmpq	$8, %rax
	movzbl	-52(%rsp), %ecx                 # 1-byte Folded Reload
	movzbl	-117(%rsp), %edi                # 1-byte Folded Reload
	cmovbl	%ecx, %edi
	movzbl	-56(%rsp), %ecx                 # 1-byte Folded Reload
	movzbl	-118(%rsp), %ebp                # 1-byte Folded Reload
	cmovbl	%ecx, %ebp
	movzbl	-60(%rsp), %ecx                 # 1-byte Folded Reload
	movzbl	-119(%rsp), %r9d                # 1-byte Folded Reload
	cmovbl	%ecx, %r9d
	cmpq	$14, %rax
	movl	$0, %edx
	adcq	$4, %rdx
	cmpq	$2, %rax
	movl	$5, %ecx
	sbbq	$0, %rcx
	cmpq	$12, %rax
	movl	$6, %r8d
	cmovbq	%r8, %rdx
	cmpq	$10, %rax
	movl	$7, %r13d
	cmovbq	%r13, %rdx
	cmpq	$4, %rax
	cmovaeq	%r8, %rcx
	cmpq	$6, %rax
	cmovaeq	%rdx, %rcx
	movq	-96(%rsp), %rdx                 # 8-byte Reload
	leaq	(%rax,%rdx), %r8
	leaq	-12(%rbx), %rdx
	leal	(%rbx,%rcx), %r13d
	testb	$1, %r13b
	jne	.LBB0_167
# %bb.163:                              #   in Loop: Header=BB0_88 Depth=3
	cmpq	$639, %r8                       # imm = 0x27F
	ja	.LBB0_166
# %bb.164:                              #   in Loop: Header=BB0_88 Depth=3
	addq	-104(%rsp), %rdx                # 8-byte Folded Reload
	cmpq	$399, %rdx                      # imm = 0x18F
	ja	.LBB0_166
# %bb.165:                              #   in Loop: Header=BB0_88 Depth=3
	leaq	(%rdx,%rdx,4), %rdx
	shlq	$7, %rdx
	addq	%r8, %rdx
	leaq	(%rdx,%rdx,2), %rdx
	movb	%dil, (%rsi,%rdx)
	movb	%bpl, 1(%rsi,%rdx)
	movb	%r9b, 2(%rsi,%rdx)
.LBB0_166:                              #   in Loop: Header=BB0_88 Depth=3
	addq	$-11, %rbx
	movq	%rbx, %rdx
.LBB0_167:                              #   in Loop: Header=BB0_88 Depth=3
	leaq	(%r15,%rdx), %rbx
	imulq	$1920, %rbx, %rbx               # imm = 0x780
	addq	%r10, %rbx
	jmp	.LBB0_168
	.p2align	4
.LBB0_174:                              #   in Loop: Header=BB0_168 Depth=4
	leaq	2(%rdx), %r13
	incq	%rdx
	addq	$3840, %rbx                     # imm = 0xF00
	cmpq	%rcx, %rdx
	movq	%r13, %rdx
	jge	.LBB0_175
.LBB0_168:                              #   Parent Loop BB0_4 Depth=1
                                        #     Parent Loop BB0_6 Depth=2
                                        #       Parent Loop BB0_88 Depth=3
                                        # =>      This Inner Loop Header: Depth=4
	cmpq	$639, %r8                       # imm = 0x27F
	ja	.LBB0_171
# %bb.169:                              #   in Loop: Header=BB0_168 Depth=4
	leaq	(%r15,%rdx), %r13
	cmpq	$399, %r13                      # imm = 0x18F
	ja	.LBB0_171
# %bb.170:                              #   in Loop: Header=BB0_168 Depth=4
	movb	%dil, -1920(%rbx)
	movb	%bpl, -1919(%rbx)
	movb	%r9b, -1918(%rbx)
.LBB0_171:                              #   in Loop: Header=BB0_168 Depth=4
	cmpq	$639, %r8                       # imm = 0x27F
	ja	.LBB0_174
# %bb.172:                              #   in Loop: Header=BB0_168 Depth=4
	leaq	(%r15,%rdx), %r13
	incq	%r13
	cmpq	$399, %r13                      # imm = 0x18F
	ja	.LBB0_174
# %bb.173:                              #   in Loop: Header=BB0_168 Depth=4
	movb	%dil, (%rbx)
	movb	%bpl, 1(%rbx)
	movb	%r9b, 2(%rbx)
	jmp	.LBB0_174
	.p2align	4
.LBB0_91:                               #   in Loop: Header=BB0_6 Depth=2
	movq	-104(%rsp), %rax                # 8-byte Reload
	addq	$-12, %rax
	movq	-88(%rsp), %rdi                 # 8-byte Reload
	movq	%rdi, %rcx
	movq	-32(%rsp), %r8                  # 8-byte Reload
	subq	%r8, %rcx
	leaq	(%r15,%r15,4), %rdx
	shlq	$7, %rdx
	addq	%rdi, %rdx
	subq	%r8, %rdx
	addq	$-7680, %rdx                    # imm = 0xE200
	xorl	%edi, %edi
	jmp	.LBB0_92
	.p2align	4
.LBB0_104:                              #   in Loop: Header=BB0_92 Depth=3
	incq	%rdi
	addq	$640, %rdx                      # imm = 0x280
	cmpq	$8, %rdi
	je	.LBB0_105
.LBB0_92:                               #   Parent Loop BB0_4 Depth=1
                                        #     Parent Loop BB0_6 Depth=2
                                        # =>    This Loop Header: Depth=3
                                        #         Child Loop BB0_93 Depth 4
	leaq	LEN(%rip), %r8
	movl	(%r8,%rdi,4), %r9d
	leaq	START(%rip), %r8
	movslq	(%r8,%rdi,4), %r10
	leaq	(%rax,%rdi), %r8
	cmpl	$2, %r9d
	movl	$1, %ebx
	cmovll	%ebx, %r9d
	movl	%r9d, %r15d
	andl	$2147483646, %r15d              # imm = 0x7FFFFFFE
	leaq	(%rcx,%r10), %rbx
	addq	%rdx, %r10
	leaq	(%r10,%r10,2), %r10
	leaq	2(%rsi), %r13
	addq	%r13, %r10
	jmp	.LBB0_93
	.p2align	4
.LBB0_99:                               #   in Loop: Header=BB0_93 Depth=4
	addq	$2, %rbx
	addq	$6, %r10
	addq	$-2, %r15
	je	.LBB0_100
.LBB0_93:                               #   Parent Loop BB0_4 Depth=1
                                        #     Parent Loop BB0_6 Depth=2
                                        #       Parent Loop BB0_92 Depth=3
                                        # =>      This Inner Loop Header: Depth=4
	cmpq	$399, %r8                       # imm = 0x18F
	ja	.LBB0_96
# %bb.94:                               #   in Loop: Header=BB0_93 Depth=4
	cmpq	$639, %rbx                      # imm = 0x27F
	ja	.LBB0_96
# %bb.95:                               #   in Loop: Header=BB0_93 Depth=4
	movb	%r12b, -2(%r10)
	movb	%r14b, -1(%r10)
	movb	%r11b, (%r10)
.LBB0_96:                               #   in Loop: Header=BB0_93 Depth=4
	cmpq	$399, %r8                       # imm = 0x18F
	ja	.LBB0_99
# %bb.97:                               #   in Loop: Header=BB0_93 Depth=4
	leaq	1(%rbx), %r13
	cmpq	$639, %r13                      # imm = 0x27F
	ja	.LBB0_99
# %bb.98:                               #   in Loop: Header=BB0_93 Depth=4
	movb	%r12b, 1(%r10)
	movb	%r14b, 2(%r10)
	movb	%r11b, 3(%r10)
	jmp	.LBB0_99
	.p2align	4
.LBB0_100:                              #   in Loop: Header=BB0_92 Depth=3
	testb	$1, %r9b
	je	.LBB0_104
# %bb.101:                              #   in Loop: Header=BB0_92 Depth=3
	cmpq	$399, %r8                       # imm = 0x18F
	ja	.LBB0_104
# %bb.102:                              #   in Loop: Header=BB0_92 Depth=3
	cmpq	$639, %rbx                      # imm = 0x27F
	ja	.LBB0_104
# %bb.103:                              #   in Loop: Header=BB0_92 Depth=3
	movb	%r12b, -2(%r10)
	movb	%r14b, -1(%r10)
	movb	%r11b, (%r10)
	jmp	.LBB0_104
	.p2align	4
.LBB0_105:                              #   in Loop: Header=BB0_6 Depth=2
	addq	$3, -96(%rsp)                   # 8-byte Folded Spill
	movq	-104(%rsp), %r13                # 8-byte Reload
	leaq	-3(%r13), %r11
	xorl	%r14d, %r14d
	movq	-80(%rsp), %rdi                 # 8-byte Reload
	jmp	.LBB0_106
	.p2align	4
.LBB0_156:                              #   in Loop: Header=BB0_106 Depth=3
	incq	%r14
	cmpq	$64, %r14
	je	.LBB0_157
.LBB0_106:                              #   Parent Loop BB0_4 Depth=1
                                        #     Parent Loop BB0_6 Depth=2
                                        # =>    This Inner Loop Header: Depth=3
	movzbl	34(%rdi,%r14,4), %r15d
	leal	-4(%r15), %eax
	cmpb	$-3, %al
	jb	.LBB0_156
# %bb.107:                              #   in Loop: Header=BB0_106 Depth=3
	movzwl	32(%rdi,%r14,4), %eax
	cmpq	%rax, 8(%rsp)                   # 8-byte Folded Reload
	jne	.LBB0_156
# %bb.108:                              #   in Loop: Header=BB0_106 Depth=3
	movl	%r14d, %ecx
	andl	$3, %ecx
	movl	%r14d, %eax
	shrl	$2, %eax
	andl	$1, %eax
	leaq	(%r11,%rax), %r12
	movq	%r12, %rdx
	shlq	$7, %rdx
	leaq	(%rdx,%rdx,4), %rdx
	cmpq	$399, %r12                      # imm = 0x18F
	ja	.LBB0_111
# %bb.109:                              #   in Loop: Header=BB0_106 Depth=3
	movq	-96(%rsp), %rdi                 # 8-byte Reload
	leaq	(%rdi,%rcx,2), %r8
	incq	%r8
	cmpq	$639, %r8                       # imm = 0x27F
	ja	.LBB0_111
# %bb.110:                              #   in Loop: Header=BB0_106 Depth=3
	addq	%rdx, %r8
	leaq	(%r8,%r8,2), %r8
	movw	$-15120, (%rsi,%r8)             # imm = 0xC4F0
	movb	$-96, 2(%rsi,%r8)
.LBB0_111:                              #   in Loop: Header=BB0_106 Depth=3
	movq	-96(%rsp), %rdi                 # 8-byte Reload
	leaq	(%rdi,%rcx,2), %r10
	leaq	2(%r10), %rcx
	cmpq	$399, %r12                      # imm = 0x18F
	ja	.LBB0_114
# %bb.112:                              #   in Loop: Header=BB0_106 Depth=3
	cmpq	$639, %rcx                      # imm = 0x27F
	ja	.LBB0_114
# %bb.113:                              #   in Loop: Header=BB0_106 Depth=3
	addq	%rcx, %rdx
	leaq	(%rdx,%rdx,2), %rdx
	movw	$-15120, (%rsi,%rdx)            # imm = 0xC4F0
	movb	$-96, 2(%rsi,%rdx)
.LBB0_114:                              #   in Loop: Header=BB0_106 Depth=3
	leaq	1(%r12), %r9
	movq	%r9, %r8
	shlq	$7, %r8
	leaq	1(%r10), %rdx
	leaq	(%r8,%r8,4), %r8
	cmpq	$399, %r9                       # imm = 0x18F
	ja	.LBB0_117
# %bb.115:                              #   in Loop: Header=BB0_106 Depth=3
	cmpq	$639, %rdx                      # imm = 0x27F
	ja	.LBB0_117
# %bb.116:                              #   in Loop: Header=BB0_106 Depth=3
	leaq	(%rdx,%r8), %rbx
	leaq	(%rbx,%rbx,2), %rbx
	movw	$-15120, (%rsi,%rbx)            # imm = 0xC4F0
	movb	$-96, 2(%rsi,%rbx)
.LBB0_117:                              #   in Loop: Header=BB0_106 Depth=3
	cmpq	$399, %r9                       # imm = 0x18F
	ja	.LBB0_120
# %bb.118:                              #   in Loop: Header=BB0_106 Depth=3
	cmpq	$639, %rcx                      # imm = 0x27F
	ja	.LBB0_120
# %bb.119:                              #   in Loop: Header=BB0_106 Depth=3
	addq	%rcx, %r8
	leaq	(%r8,%r8,2), %r8
	movw	$-15120, (%rsi,%r8)             # imm = 0xC4F0
	movb	$-96, 2(%rsi,%r8)
.LBB0_120:                              #   in Loop: Header=BB0_106 Depth=3
	leaq	(%r15,%r15,2), %r9
	leaq	GUEST(%rip), %rdi
	addq	%rdi, %r9
	leaq	2(%r12), %rbx
	movq	%rbx, %rdi
	shlq	$7, %rdi
	leaq	(%rdi,%rdi,4), %rdi
	cmpq	$399, %rbx                      # imm = 0x18F
	ja	.LBB0_123
# %bb.121:                              #   in Loop: Header=BB0_106 Depth=3
	cmpq	$639, %r10                      # imm = 0x27F
	ja	.LBB0_123
# %bb.122:                              #   in Loop: Header=BB0_106 Depth=3
	movzbl	(%r9), %r8d
	movzwl	1(%r9), %ebp
	leaq	(%r10,%rdi), %r15
	leaq	(%r15,%r15,2), %r15
	movb	%r8b, (%rsi,%r15)
	movw	%bp, 1(%rsi,%r15)
.LBB0_123:                              #   in Loop: Header=BB0_106 Depth=3
	cmpq	$399, %rbx                      # imm = 0x18F
	ja	.LBB0_126
# %bb.124:                              #   in Loop: Header=BB0_106 Depth=3
	cmpq	$639, %rdx                      # imm = 0x27F
	ja	.LBB0_126
# %bb.125:                              #   in Loop: Header=BB0_106 Depth=3
	movzbl	(%r9), %r8d
	movzwl	1(%r9), %ebp
	leaq	(%rdx,%rdi), %r15
	leaq	(%r15,%r15,2), %r15
	movb	%r8b, (%rsi,%r15)
	movw	%bp, 1(%rsi,%r15)
.LBB0_126:                              #   in Loop: Header=BB0_106 Depth=3
	cmpq	$399, %rbx                      # imm = 0x18F
	ja	.LBB0_129
# %bb.127:                              #   in Loop: Header=BB0_106 Depth=3
	cmpq	$639, %rcx                      # imm = 0x27F
	ja	.LBB0_129
# %bb.128:                              #   in Loop: Header=BB0_106 Depth=3
	movzbl	(%r9), %r8d
	movzwl	1(%r9), %ebp
	leaq	(%rcx,%rdi), %r15
	leaq	(%r15,%r15,2), %r15
	movb	%r8b, (%rsi,%r15)
	movw	%bp, 1(%rsi,%r15)
.LBB0_129:                              #   in Loop: Header=BB0_106 Depth=3
	leaq	3(%r10), %r8
	cmpq	$399, %rbx                      # imm = 0x18F
	ja	.LBB0_132
# %bb.130:                              #   in Loop: Header=BB0_106 Depth=3
	cmpq	$639, %r8                       # imm = 0x27F
	ja	.LBB0_132
# %bb.131:                              #   in Loop: Header=BB0_106 Depth=3
	movzbl	(%r9), %ebx
	movzwl	1(%r9), %ebp
	addq	%r8, %rdi
	leaq	(%rdi,%rdi,2), %rdi
	movb	%bl, (%rsi,%rdi)
	movw	%bp, 1(%rsi,%rdi)
.LBB0_132:                              #   in Loop: Header=BB0_106 Depth=3
	addq	%r13, %rax
	movq	%rax, %rdi
	shlq	$7, %rdi
	leaq	(%rdi,%rdi,4), %rdi
	cmpq	$399, %rax                      # imm = 0x18F
	ja	.LBB0_135
# %bb.133:                              #   in Loop: Header=BB0_106 Depth=3
	cmpq	$639, %rdx                      # imm = 0x27F
	ja	.LBB0_135
# %bb.134:                              #   in Loop: Header=BB0_106 Depth=3
	movzbl	(%r9), %ebx
	movzwl	1(%r9), %ebp
	leaq	(%rdx,%rdi), %r15
	leaq	(%r15,%r15,2), %r15
	movb	%bl, (%rsi,%r15)
	movw	%bp, 1(%rsi,%r15)
.LBB0_135:                              #   in Loop: Header=BB0_106 Depth=3
	cmpq	$399, %rax                      # imm = 0x18F
	ja	.LBB0_138
# %bb.136:                              #   in Loop: Header=BB0_106 Depth=3
	cmpq	$639, %rcx                      # imm = 0x27F
	ja	.LBB0_138
# %bb.137:                              #   in Loop: Header=BB0_106 Depth=3
	movzbl	(%r9), %eax
	movzwl	1(%r9), %ebx
	addq	%rcx, %rdi
	leaq	(%rdi,%rdi,2), %rdi
	movb	%al, (%rsi,%rdi)
	movw	%bx, 1(%rsi,%rdi)
.LBB0_138:                              #   in Loop: Header=BB0_106 Depth=3
	leaq	4(%r12), %rdi
	movq	%rdi, %rax
	shlq	$7, %rax
	leaq	(%rax,%rax,4), %rax
	cmpq	$399, %rdi                      # imm = 0x18F
	ja	.LBB0_141
# %bb.139:                              #   in Loop: Header=BB0_106 Depth=3
	cmpq	$639, %rdx                      # imm = 0x27F
	ja	.LBB0_141
# %bb.140:                              #   in Loop: Header=BB0_106 Depth=3
	movzbl	(%r9), %ebx
	movzwl	1(%r9), %ebp
	addq	%rax, %rdx
	leaq	(%rdx,%rdx,2), %rdx
	movb	%bl, (%rsi,%rdx)
	movw	%bp, 1(%rsi,%rdx)
.LBB0_141:                              #   in Loop: Header=BB0_106 Depth=3
	cmpq	$399, %rdi                      # imm = 0x18F
	ja	.LBB0_144
# %bb.142:                              #   in Loop: Header=BB0_106 Depth=3
	cmpq	$639, %rcx                      # imm = 0x27F
	ja	.LBB0_144
# %bb.143:                              #   in Loop: Header=BB0_106 Depth=3
	movzbl	(%r9), %edx
	movzwl	1(%r9), %edi
	addq	%rax, %rcx
	leaq	(%rcx,%rcx,2), %rax
	movb	%dl, (%rsi,%rax)
	movw	%di, 1(%rsi,%rax)
.LBB0_144:                              #   in Loop: Header=BB0_106 Depth=3
	leaq	5(%r12), %rcx
	movq	%rcx, %rax
	shlq	$7, %rax
	leaq	(%rax,%rax,4), %rax
	cmpq	$399, %rcx                      # imm = 0x18F
	ja	.LBB0_147
# %bb.145:                              #   in Loop: Header=BB0_106 Depth=3
	cmpq	$639, %r10                      # imm = 0x27F
	ja	.LBB0_147
# %bb.146:                              #   in Loop: Header=BB0_106 Depth=3
	leaq	(%r10,%rax), %rdx
	leaq	(%rdx,%rdx,2), %rdx
	movw	$15420, (%rsi,%rdx)             # imm = 0x3C3C
	movb	$70, 2(%rsi,%rdx)
.LBB0_147:                              #   in Loop: Header=BB0_106 Depth=3
	cmpq	$399, %rcx                      # imm = 0x18F
	ja	.LBB0_150
# %bb.148:                              #   in Loop: Header=BB0_106 Depth=3
	cmpq	$639, %r8                       # imm = 0x27F
	ja	.LBB0_150
# %bb.149:                              #   in Loop: Header=BB0_106 Depth=3
	addq	%r8, %rax
	leaq	(%rax,%rax,2), %rax
	movw	$15420, (%rsi,%rax)             # imm = 0x3C3C
	movb	$70, 2(%rsi,%rax)
.LBB0_150:                              #   in Loop: Header=BB0_106 Depth=3
	addq	$6, %r12
	movq	%r12, %rax
	shlq	$7, %rax
	leaq	(%rax,%rax,4), %rax
	cmpq	$399, %r12                      # imm = 0x18F
	ja	.LBB0_153
# %bb.151:                              #   in Loop: Header=BB0_106 Depth=3
	cmpq	$639, %r10                      # imm = 0x27F
	ja	.LBB0_153
# %bb.152:                              #   in Loop: Header=BB0_106 Depth=3
	addq	%rax, %r10
	leaq	(%r10,%r10,2), %rcx
	movw	$15420, (%rsi,%rcx)             # imm = 0x3C3C
	movb	$70, 2(%rsi,%rcx)
.LBB0_153:                              #   in Loop: Header=BB0_106 Depth=3
	cmpq	$399, %r12                      # imm = 0x18F
	movq	-80(%rsp), %rdi                 # 8-byte Reload
	ja	.LBB0_156
# %bb.154:                              #   in Loop: Header=BB0_106 Depth=3
	cmpq	$639, %r8                       # imm = 0x27F
	ja	.LBB0_156
# %bb.155:                              #   in Loop: Header=BB0_106 Depth=3
	addq	%rax, %r8
	leaq	(%r8,%r8,2), %rax
	movw	$15420, (%rsi,%rax)             # imm = 0x3C3C
	movb	$70, 2(%rsi,%rax)
	jmp	.LBB0_156
.LBB0_23:
	movl	16(%rdi), %ecx
	xorl	%eax, %eax
	movl	$3435973837, %edx               # imm = 0xCCCCCCCD
	.p2align	4
.LBB0_24:                               # =>This Inner Loop Header: Depth=1
	movl	%ecx, %edi
	imulq	%rdx, %rdi
	shrq	$35, %rdi
	leal	(%rdi,%rdi), %r8d
	leal	(%r8,%r8,4), %r8d
	movl	%ecx, %r9d
	subl	%r8d, %r9d
	orb	$48, %r9b
	movb	%r9b, 16(%rsp,%rax)
	incq	%rax
	cmpl	$9, %ecx
	movl	%edi, %ecx
	ja	.LBB0_24
# %bb.25:
	leaq	-1(%rax), %rcx
	movl	$24984, %edx                    # imm = 0x6198
	leaq	FONT(%rip), %rdi
	jmp	.LBB0_26
	.p2align	4
.LBB0_56:                               #   in Loop: Header=BB0_26 Depth=1
	addl	$24, %edx
	decq	%rax
	addq	$-1, %rcx
	jae	.LBB0_57
.LBB0_26:                               # =>This Inner Loop Header: Depth=1
	movsbq	15(%rsp,%rax), %r8
	shlq	$4, %r8
	cmpb	$49, -768(%r8,%rdi)
	jne	.LBB0_28
# %bb.27:                               #   in Loop: Header=BB0_26 Depth=1
	leal	-17292(%rdx), %r9d
	movw	$-3856, 4(%rsi,%r9)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r9)         # imm = 0xF0F0F0F0
	leal	-15372(%rdx), %r9d
	movw	$-3856, 4(%rsi,%r9)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r9)         # imm = 0xF0F0F0F0
.LBB0_28:                               #   in Loop: Header=BB0_26 Depth=1
	addq	%rdi, %r8
	cmpb	$49, -767(%r8)
	je	.LBB0_29
# %bb.30:                               #   in Loop: Header=BB0_26 Depth=1
	cmpb	$49, -766(%r8)
	je	.LBB0_31
.LBB0_32:                               #   in Loop: Header=BB0_26 Depth=1
	cmpb	$49, -765(%r8)
	je	.LBB0_33
.LBB0_34:                               #   in Loop: Header=BB0_26 Depth=1
	cmpb	$49, -764(%r8)
	je	.LBB0_35
.LBB0_36:                               #   in Loop: Header=BB0_26 Depth=1
	cmpb	$49, -763(%r8)
	je	.LBB0_37
.LBB0_38:                               #   in Loop: Header=BB0_26 Depth=1
	cmpb	$49, -762(%r8)
	je	.LBB0_39
.LBB0_40:                               #   in Loop: Header=BB0_26 Depth=1
	cmpb	$49, -761(%r8)
	je	.LBB0_41
.LBB0_42:                               #   in Loop: Header=BB0_26 Depth=1
	cmpb	$49, -760(%r8)
	je	.LBB0_43
.LBB0_44:                               #   in Loop: Header=BB0_26 Depth=1
	cmpb	$49, -759(%r8)
	je	.LBB0_45
.LBB0_46:                               #   in Loop: Header=BB0_26 Depth=1
	cmpb	$49, -758(%r8)
	je	.LBB0_47
.LBB0_48:                               #   in Loop: Header=BB0_26 Depth=1
	cmpb	$49, -757(%r8)
	je	.LBB0_49
.LBB0_50:                               #   in Loop: Header=BB0_26 Depth=1
	cmpb	$49, -756(%r8)
	je	.LBB0_51
.LBB0_52:                               #   in Loop: Header=BB0_26 Depth=1
	cmpb	$49, -755(%r8)
	je	.LBB0_53
.LBB0_54:                               #   in Loop: Header=BB0_26 Depth=1
	cmpb	$49, -754(%r8)
	jne	.LBB0_56
	jmp	.LBB0_55
	.p2align	4
.LBB0_29:                               #   in Loop: Header=BB0_26 Depth=1
	leal	-17286(%rdx), %r9d
	movw	$-3856, 4(%rsi,%r9)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r9)         # imm = 0xF0F0F0F0
	leal	-15366(%rdx), %r9d
	movw	$-3856, 4(%rsi,%r9)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r9)         # imm = 0xF0F0F0F0
	cmpb	$49, -766(%r8)
	jne	.LBB0_32
.LBB0_31:                               #   in Loop: Header=BB0_26 Depth=1
	leal	-17280(%rdx), %r9d
	movw	$-3856, 4(%rsi,%r9)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r9)         # imm = 0xF0F0F0F0
	leal	-15360(%rdx), %r9d
	movw	$-3856, 4(%rsi,%r9)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r9)         # imm = 0xF0F0F0F0
	cmpb	$49, -765(%r8)
	jne	.LBB0_34
.LBB0_33:                               #   in Loop: Header=BB0_26 Depth=1
	leal	-13452(%rdx), %r9d
	movw	$-3856, 4(%rsi,%r9)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r9)         # imm = 0xF0F0F0F0
	leal	-11532(%rdx), %r9d
	movw	$-3856, 4(%rsi,%r9)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r9)         # imm = 0xF0F0F0F0
	cmpb	$49, -764(%r8)
	jne	.LBB0_36
.LBB0_35:                               #   in Loop: Header=BB0_26 Depth=1
	leal	-13446(%rdx), %r9d
	movw	$-3856, 4(%rsi,%r9)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r9)         # imm = 0xF0F0F0F0
	leal	-11526(%rdx), %r9d
	movw	$-3856, 4(%rsi,%r9)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r9)         # imm = 0xF0F0F0F0
	cmpb	$49, -763(%r8)
	jne	.LBB0_38
.LBB0_37:                               #   in Loop: Header=BB0_26 Depth=1
	leal	-13440(%rdx), %r9d
	movw	$-3856, 4(%rsi,%r9)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r9)         # imm = 0xF0F0F0F0
	leal	-11520(%rdx), %r9d
	movw	$-3856, 4(%rsi,%r9)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r9)         # imm = 0xF0F0F0F0
	cmpb	$49, -762(%r8)
	jne	.LBB0_40
.LBB0_39:                               #   in Loop: Header=BB0_26 Depth=1
	leal	-9612(%rdx), %r9d
	movw	$-3856, 4(%rsi,%r9)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r9)         # imm = 0xF0F0F0F0
	leal	-7692(%rdx), %r9d
	movw	$-3856, 4(%rsi,%r9)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r9)         # imm = 0xF0F0F0F0
	cmpb	$49, -761(%r8)
	jne	.LBB0_42
.LBB0_41:                               #   in Loop: Header=BB0_26 Depth=1
	leal	-9606(%rdx), %r9d
	movw	$-3856, 4(%rsi,%r9)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r9)         # imm = 0xF0F0F0F0
	leal	-7686(%rdx), %r9d
	movw	$-3856, 4(%rsi,%r9)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r9)         # imm = 0xF0F0F0F0
	cmpb	$49, -760(%r8)
	jne	.LBB0_44
.LBB0_43:                               #   in Loop: Header=BB0_26 Depth=1
	leal	-9600(%rdx), %r9d
	movw	$-3856, 4(%rsi,%r9)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r9)         # imm = 0xF0F0F0F0
	leal	-7680(%rdx), %r9d
	movw	$-3856, 4(%rsi,%r9)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r9)         # imm = 0xF0F0F0F0
	cmpb	$49, -759(%r8)
	jne	.LBB0_46
.LBB0_45:                               #   in Loop: Header=BB0_26 Depth=1
	leal	-5772(%rdx), %r9d
	movw	$-3856, 4(%rsi,%r9)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r9)         # imm = 0xF0F0F0F0
	leal	-3852(%rdx), %r9d
	movw	$-3856, 4(%rsi,%r9)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r9)         # imm = 0xF0F0F0F0
	cmpb	$49, -758(%r8)
	jne	.LBB0_48
.LBB0_47:                               #   in Loop: Header=BB0_26 Depth=1
	leal	-5766(%rdx), %r9d
	movw	$-3856, 4(%rsi,%r9)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r9)         # imm = 0xF0F0F0F0
	leal	-3846(%rdx), %r9d
	movw	$-3856, 4(%rsi,%r9)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r9)         # imm = 0xF0F0F0F0
	cmpb	$49, -757(%r8)
	jne	.LBB0_50
.LBB0_49:                               #   in Loop: Header=BB0_26 Depth=1
	leal	-5760(%rdx), %r9d
	movw	$-3856, 4(%rsi,%r9)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r9)         # imm = 0xF0F0F0F0
	leal	-3840(%rdx), %r9d
	movw	$-3856, 4(%rsi,%r9)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r9)         # imm = 0xF0F0F0F0
	cmpb	$49, -756(%r8)
	jne	.LBB0_52
.LBB0_51:                               #   in Loop: Header=BB0_26 Depth=1
	leal	-1932(%rdx), %r9d
	movw	$-3856, 4(%rsi,%r9)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r9)         # imm = 0xF0F0F0F0
	leal	-12(%rdx), %r9d
	movw	$-3856, 4(%rsi,%r9)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r9)         # imm = 0xF0F0F0F0
	cmpb	$49, -755(%r8)
	jne	.LBB0_54
.LBB0_53:                               #   in Loop: Header=BB0_26 Depth=1
	leal	-1926(%rdx), %r9d
	movw	$-3856, 4(%rsi,%r9)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r9)         # imm = 0xF0F0F0F0
	leal	-6(%rdx), %r9d
	movw	$-3856, 4(%rsi,%r9)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r9)         # imm = 0xF0F0F0F0
	cmpb	$49, -754(%r8)
	jne	.LBB0_56
.LBB0_55:                               #   in Loop: Header=BB0_26 Depth=1
	leal	-1920(%rdx), %r8d
	movw	$-3856, 4(%rsi,%r8)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r8)         # imm = 0xF0F0F0F0
	movl	%edx, %r8d
	movw	$-3856, 4(%rsi,%r8)             # imm = 0xF0F0
	movl	$-252645136, (%rsi,%r8)         # imm = 0xF0F0F0F0
	jmp	.LBB0_56
.LBB0_57:
	addq	$40, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.Lfunc_end0:
	.size	render_frame, .Lfunc_end0-render_frame
                                        # -- End function
	.type	RIDE,@object                    # @RIDE
	.section	.rodata,"a",@progbits
RIDE:
	.byte	90                              # 0x5a
	.byte	120                             # 0x78
	.byte	200                             # 0xc8
	.byte	232                             # 0xe8
	.byte	196                             # 0xc4
	.byte	64                              # 0x40
	.byte	226                             # 0xe2
	.byte	80                              # 0x50
	.byte	140                             # 0x8c
	.byte	96                              # 0x60
	.byte	200                             # 0xc8
	.byte	186                             # 0xba
	.byte	128                             # 0x80
	.byte	128                             # 0x80
	.byte	128                             # 0x80
	.size	RIDE, 15

	.type	GUEST,@object                   # @GUEST
GUEST:
	.zero	3
	.byte	250                             # 0xfa
	.byte	250                             # 0xfa
	.byte	250                             # 0xfa
	.byte	150                             # 0x96
	.byte	150                             # 0x96
	.byte	160                             # 0xa0
	.byte	255                             # 0xff
	.byte	214                             # 0xd6
	.byte	120                             # 0x78
	.size	GUEST, 12

	.type	FONT,@object                    # @FONT
	.p2align	4, 0x0
FONT:
	.asciz	"111101101101111"
	.asciz	"010110010010111"
	.asciz	"111001111100111"
	.asciz	"111001111001111"
	.asciz	"101101111001001"
	.asciz	"111100111001111"
	.asciz	"111100111101111"
	.asciz	"111001010010010"
	.asciz	"111101111101111"
	.asciz	"111101111001111"
	.size	FONT, 160

	.type	LEN,@object                     # @LEN
	.section	.rodata.cst32,"aM",@progbits,32
	.p2align	4, 0x0
LEN:
	.long	4                               # 0x4
	.long	8                               # 0x8
	.long	12                              # 0xc
	.long	16                              # 0x10
	.long	16                              # 0x10
	.long	12                              # 0xc
	.long	8                               # 0x8
	.long	4                               # 0x4
	.size	LEN, 32

	.type	START,@object                   # @START
	.p2align	4, 0x0
START:
	.long	6                               # 0x6
	.long	4                               # 0x4
	.long	2                               # 0x2
	.long	0                               # 0x0
	.long	0                               # 0x0
	.long	2                               # 0x2
	.long	4                               # 0x4
	.long	6                               # 0x6
	.size	START, 32

	.section	".note.GNU-stack","",@progbits
