const std = @import("std");
const reg = @import("registers.zig");
const TranslationTables = @import("page_table.zig").TranslationTables;

/// Drops from EL2 to EL1 and continues with the given translation setup.
///
/// Must be called in EL2 with VHE disabled (HCR_EL2.E2H = 0) and after exiting boot services. Then the
/// EL1 registers do not affect the running code, so the EL1 MMU can be enabled before the eret.
///
/// The running code and the stack must be identity mapped in the given tables. This has to stay a
/// single asm block, as the stack pointer is handed from SP_EL2 to SP_EL1.
pub fn dropELAndSwitchTables(tables: TranslationTables, tcr: reg.TCR_EL1, mair_value: reg.MAIR_EL1) void {
    var hcr = std.mem.zeroes(reg.HCR_EL2);
    hcr.rw = true;

    var sctlr = std.mem.zeroes(reg.SCTLR_EL1);
    sctlr.m = true;
    sctlr.c = true;
    sctlr.i = true;
    // RES1 without newer extensions
    sctlr.eos = true;
    sctlr.tscxt = true;
    sctlr.eis = true;
    sctlr.span = true;
    sctlr.ntlsmd = true;
    sctlr.lsmaoe = true;

    // The kernel may use FP/SIMD from the first instruction on, so neither EL1 nor EL2 may trap it.
    var cpacr = std.mem.zeroes(reg.CPACR_EL1);
    cpacr.fpen = 0b11;

    var cptr = std.mem.zeroes(reg.CPTR_EL2);
    cptr.tfp = false;
    // RES1 without SVE/SME
    cptr.tz = true;
    cptr.tsm = true;
    // always RES1: reserved, but software has to write them as 1
    cptr._r0 = 0xFF;
    cptr._r1 = 1;
    cptr._r2 = 1;

    var cnthctl = std.mem.zeroes(reg.CNTHCTL_EL2);
    cnthctl.el1pcten = true;
    cnthctl.el1pcen = true;

    // EL1h with all interrupts masked
    var spsr = std.mem.zeroes(reg.SPSR_EL2);
    spsr.m = 0b0101;
    spsr.d = true;
    spsr.a = true;
    spsr.i = true;
    spsr.f = true;

    asm volatile (
        \\ msr daifset, #0xf
        \\ dsb ish
        // hypervisor configuration: do not trap or virtualize anything
        \\ msr hcr_el2, %[hcr]
        \\ msr cptr_el2, %[cptr]
        \\ msr cnthctl_el2, %[cnthctl]
        \\ msr cntvoff_el2, xzr
        \\ msr vttbr_el2, xzr
        \\ mrs x9, midr_el1
        \\ msr vpidr_el2, x9
        \\ mrs x9, mpidr_el1
        \\ msr vmpidr_el2, x9
        \\ isb
        // EL1 translation
        \\ msr cpacr_el1, %[cpacr]
        \\ msr mair_el1, %[mair]
        \\ msr tcr_el1, %[tcr]
        \\ msr ttbr0_el1, %[ttbr0]
        \\ msr ttbr1_el1, %[ttbr1]
        \\ isb
        \\ tlbi alle1
        \\ dsb nsh
        \\ isb
        \\ msr sctlr_el1, %[sctlr]
        // return to label 1 in EL1 on the same stack
        \\ mov x9, sp
        \\ msr sp_el1, x9
        \\ adr x9, 1f
        \\ msr elr_el2, x9
        \\ msr spsr_el2, %[spsr]
        \\ isb
        \\ eret
        \\1:
        :
        : [hcr] "r" (hcr),
          [cptr] "r" (cptr),
          [cnthctl] "r" (cnthctl),
          [cpacr] "r" (cpacr),
          [mair] "r" (mair_value),
          [tcr] "r" (tcr),
          [ttbr0] "r" (tables.ttbr0),
          [ttbr1] "r" (tables.ttbr1),
          [sctlr] "r" (sctlr),
          [spsr] "r" (spsr),
        : .{ .x9 = true, .memory = true });
}
