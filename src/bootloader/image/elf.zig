// Taken from std.elf, does not work anymore since std's IO and UEFI changes

const std = @import("std");
const elf = std.elf;
const Header = elf.Header;
const Elf64_Phdr = elf.Elf64.Phdr;
const Elf32_Phdr = elf.Elf32.Phdr;
const UEFIReader = @import("UEFIReader.zig");

pub const ProgramHeaderIterator = struct {
    elf_header: Header,
    file_reader: *UEFIReader,
    index: usize = 0,

    pub fn next(it: *ProgramHeaderIterator) !?Elf64_Phdr {
        if (it.index >= it.elf_header.phnum) return null;
        defer it.index += 1;

        const size: u64 = if (it.elf_header.is_64) @sizeOf(Elf64_Phdr) else @sizeOf(Elf32_Phdr);
        const offset = it.elf_header.phoff + size * it.index;
        try it.file_reader.seekTo(offset);

        return takePhdr(&it.file_reader.interface, it.elf_header);
    }

    pub fn reset(it: *ProgramHeaderIterator) void {
        it.index = 0;
    }
};

fn takePhdr(reader: *std.Io.Reader, elf_header: Header) !?Elf64_Phdr {
    if (elf_header.is_64) {
        const phdr = try reader.takeStruct(Elf64_Phdr, elf_header.endian);
        return phdr;
    }

    const phdr = try reader.takeStruct(Elf32_Phdr, elf_header.endian);
    return .{
        .type = phdr.type,
        .offset = phdr.offset,
        .vaddr = phdr.vaddr,
        .paddr = phdr.paddr,
        .filesz = phdr.filesz,
        .memsz = phdr.memsz,
        .flags = phdr.flags,
        .@"align" = phdr.@"align",
    };
}
