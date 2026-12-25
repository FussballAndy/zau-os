const std = @import("std");

/// Name of a register struct without its namespace, e.g. "aarch64.registers.TCR_EL1" -> "TCR_EL1"
fn registerName(comptime Register: type) []const u8 {
    const full_name = @typeName(Register);
    const start = if (std.mem.lastIndexOfScalar(u8, full_name, '.')) |dot| dot + 1 else 0;
    return full_name[start..];
}

pub fn read(comptime Register: type) Register {
    return asm volatile ("mrs %[res], " ++ registerName(Register)
        : [res] "=r" (-> Register),
    );
}

/// Writing a read-only register is rejected by the assembler.
pub fn write(value: anytype) void {
    asm volatile ("msr " ++ registerName(@TypeOf(value)) ++ ", %[val]"
        :
        : [val] "r" (value),
    );
}

// https://developer.arm.com/documentation/ddi0601/2025-12/AArch64-Registers/SCTLR-EL1--System-Control-Register--EL1-
pub const SCTLR_EL1 = packed struct(u64) {
    m: bool,
    a: bool,
    c: bool,
    _u0: u8,
    eos: bool,
    i: bool,
    _u1: u7,
    tscxt: bool,
    _u2: u1,
    eis: bool,
    span: bool,
    e0e: bool,
    ee: bool,
    _u3: u2,
    ntlsmd: bool,
    lsmaoe: bool,
    _u4: u34,
};

pub const CPACR_EL1 = packed struct(u64) {
    _u0: u20,
    fpen: u2,
    _u1: u42,
};

pub const TCR_EL1 = packed struct(u64) {
    t0sz: u6,
    _u0: bool,
    epd0: bool,
    irgn0: u2,
    orgn0: u2,
    sh0: u2,
    tg0: u2,
    t1sz: u6,
    a1: bool,
    epd1: bool,
    irgn1: u2,
    orgn1: u2,
    sh1: u2,
    tg1: u2,
    ips: u3,
    _u1: u29,
};

pub const MAIR_EL1 = packed struct(u64) {
    _attrs: u64,

    pub fn set_attr(self: *@This(), index: u8, value: u8) void {
        const raw: [*]u8 = @ptrCast(self);
        raw[index] = value;
    }
};

pub const CurrentEL = packed struct(u64) {
    _u0: u2,
    el: u2,
    _u1: u60,
};

pub const HCR_EL2 = packed struct(u64) {
    _u0: u31,
    rw: bool,
    _u1: u2,
    e2h: bool,
    _u2: u29,
};

/// Layout for HCR_EL2.E2H = 0.
pub const CPTR_EL2 = packed struct(u64) {
    _r0: u8,
    tz: bool,
    _r1: u1,
    tfp: bool,
    _u0: u1,
    tsm: bool,
    _r2: u1,
    _u1: u50,
};

/// Layout for HCR_EL2.E2H = 0.
pub const CNTHCTL_EL2 = packed struct(u64) {
    el1pcten: bool,
    el1pcen: bool,
    _u0: u62,
};

pub const SPSR_EL2 = packed struct(u64) {
    m: u4,
    m_aarch32: bool,
    _u0: u1,
    f: bool,
    i: bool,
    a: bool,
    d: bool,
    _u1: u54,
};

pub const CTR_EL0 = packed struct(u64) {
    /// log2 of the smallest instruction cache line size in 4 byte words
    imin_line: u4,
    _u0: u10,
    l1ip: u2,
    /// log2 of the smallest data cache line size in 4 byte words
    dmin_line: u4,
    erg: u4,
    cwg: u4,
    idc: bool,
    dic: bool,
    _u1: bool,
    _r0: bool,
    tmin_line: u6,
    _u2: u26,

    /// Smallest data cache line size in bytes
    pub fn dataLineSize(self: @This()) usize {
        return @as(usize, 4) << self.dmin_line;
    }
};

pub const TTBR0_EL1 = packed struct(u64) {
    cnp: bool,
    skl: u2,
    _u0: u2,
    baddr: u43,
    asid: u16,
};

pub const TTBR1_EL1 = packed struct(u64) {
    cnp: bool,
    skl: u2,
    _u0: u2,
    baddr: u43,
    asid: u16,
};
