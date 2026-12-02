#pragma once
#define _GNU_SOURCE
#include <setjmp.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>

struct abi_report { uint64_t clobbered, rsp_delta, df_set; };
uint64_t abi_call(const void *fn, uint64_t a0, uint64_t a1, uint64_t a2, struct abi_report *rep);

static const char *const callee_saved[] = {"rbx", "rbp", "r12", "r13", "r14", "r15"};

struct guarded { uint8_t *base; size_t span; };

static void fail_exit(void) { fflush(stdout); _exit(1); }

static uint8_t *guarded_alloc(struct guarded *g, size_t bytes) {
    size_t page = 4096, body = (bytes + page - 1) / page * page;
    if (body == 0) body = page;
    g->span = body + 2 * page;
    g->base = mmap(NULL, g->span, PROT_NONE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    if (g->base == MAP_FAILED) { perror("mmap"); exit(2); }
    mprotect(g->base + page, body, PROT_READ | PROT_WRITE);
    return g->base + page + body - bytes;
}

static uint8_t *guarded_alloc_low(struct guarded *g, size_t bytes) {
    guarded_alloc(g, bytes);
    return g->base + 4096;
}

static void guarded_seal(struct guarded *g) {
    mprotect(g->base + 4096, g->span - 2 * 4096, PROT_READ);
}

static void guarded_free(struct guarded *g) { munmap(g->base, g->span); }

static const char *current_case = "";
static char case_buf[1 << 16];

static void on_fault(int sig, siginfo_t *si, void *ctx) {
    (void)ctx;
    char msg[1024];
    int n = snprintf(msg, sizeof msg,
        "GATE FAILED: runtime-abi\nsignal %d (%s) at address %p while running: %s\n"
        "This means an access outside the argument buffers (they end at unmapped guard pages), "
        "a write to a read-only input, or a bad jump.\n",
        sig, sig == SIGSEGV ? "SIGSEGV" : sig == SIGBUS ? "SIGBUS" : sig == SIGFPE ? "SIGFPE" : sig == SIGILL ? "SIGILL" : "signal",
        si->si_addr, current_case);
    write(1, msg, n < (int)sizeof msg ? (size_t)n : sizeof msg - 1);
    write(1, case_buf, strnlen(case_buf, sizeof case_buf));
    write(1, "\n", 1);
    _exit(1);
}

static void install_fault_handler(void) {
    static uint8_t altstack[1 << 16];
    stack_t ss = {.ss_sp = altstack, .ss_size = sizeof altstack};
    sigaltstack(&ss, NULL);
    struct sigaction sa = {0};
    sa.sa_sigaction = on_fault;
    sa.sa_flags = SA_SIGINFO | SA_ONSTACK;
    int sigs[] = {SIGSEGV, SIGBUS, SIGFPE, SIGILL};
    for (unsigned i = 0; i < sizeof sigs / sizeof *sigs; i++) sigaction(sigs[i], &sa, NULL);
}

static void check_abi(const struct abi_report *rep, const char *fn) {
    if (rep->rsp_delta != 0) {
        printf("GATE FAILED: runtime-abi\n%s returned with rsp changed by %lld bytes\n%s\n", fn, (long long)rep->rsp_delta, case_buf);
        fail_exit();
    }
    if (rep->clobbered) {
        printf("GATE FAILED: runtime-abi\n%s did not preserve callee-saved register(s):", fn);
        for (int i = 0; i < 6; i++) if (rep->clobbered & (1u << i)) printf(" %s", callee_saved[i]);
        printf("\n%s\n", case_buf);
        fail_exit();
    }
    if (rep->df_set) {
        printf("GATE FAILED: runtime-abi\n%s returned with the direction flag set\n%s\n", fn, case_buf);
        fail_exit();
    }
}

static uint64_t garbage_hi(uint32_t v, uint64_t salt) {
    return ((0x9E3779B9ULL ^ salt) << 32) | v;
}
