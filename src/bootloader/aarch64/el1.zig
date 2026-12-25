const pt = @import("page_table.zig");
const TranslationTables = pt.TranslationTables;
const reg = @import("registers.zig");

/// Replaces the firmware's translation setup with ours. UEFI hands over with the MMU enabled, so it is
/// turned off while the registers are inconsistent with each other.
///
/// This has to stay a single asm block: with the MMU off, data accesses bypass the caches, so nothing
/// (including the stack) may be accessed in between. The running code must be identity mapped in both
/// the old and new tables. Interrupts are left masked, as the firmware's handlers are no longer valid.
pub fn switchTables(tables: TranslationTables, tcr: reg.TCR_EL1, mair_value: reg.MAIR_EL1) void {
    asm volatile (
        \\ msr daifset, #0xf
        \\ dsb ish
        \\ mrs x9, sctlr_el1
        \\ bic x10, x9, #1
        \\ msr sctlr_el1, x10
        \\ isb
        \\ msr mair_el1, %[mair]
        \\ msr tcr_el1, %[tcr]
        \\ msr ttbr0_el1, %[ttbr0]
        \\ msr ttbr1_el1, %[ttbr1]
        \\ isb
        \\ tlbi vmalle1
        \\ dsb nsh
        \\ isb
        \\ orr x9, x9, #1
        \\ msr sctlr_el1, x9
        \\ isb
        :
        : [mair] "r" (mair_value),
          [tcr] "r" (tcr),
          [ttbr0] "r" (tables.ttbr0),
          [ttbr1] "r" (tables.ttbr1),
        : .{ .x9 = true, .x10 = true, .memory = true });
}
