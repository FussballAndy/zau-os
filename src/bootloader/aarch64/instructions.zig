const std = @import("std");
const reg = @import("registers.zig");

pub fn synchronizeInstructions() void {
    asm volatile ("isb sy");
}

pub fn synchronizeData() void {
    asm volatile ("dsb nsh");
}

/// Makes freshly written code visible to instruction fetches: cleans the data cache to the point of
/// unification and then invalidates the instruction cache.
pub fn synchronizeCode(code: []const u8) void {
    const line_size = reg.read(reg.CTR_EL0).dataLineSize();

    const end = @intFromPtr(code.ptr) + code.len;
    var addr = std.mem.alignBackward(usize, @intFromPtr(code.ptr), line_size);
    while (addr < end) : (addr += line_size) {
        asm volatile ("dc cvau, %[addr]"
            :
            : [addr] "r" (addr),
            : .{ .memory = true });
    }
    asm volatile (
        \\ dsb ish
        \\ ic iallu
        \\ dsb ish
        \\ isb
        ::: .{ .memory = true });
}

pub fn invalidateTLB() void {
    asm volatile ("tlbi vmalle1");
}
