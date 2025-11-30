const std = @import("std");
const builtin = @import("builtin");
const solver = @import("solver.zig");

pub const Data = struct {
    p1: []u8,
    decks: u16,
    dealer: u8,
    dead: []u8,
    softSeventeen: bool,
};

fn getData(allocator: std.mem.Allocator) !std.json.Parsed(Data) {
    var args = try std.process.argsWithAllocator(allocator);
    defer args.deinit();
    _ = args.skip();

    const path = args.next() orelse {
        std.debug.print("Usage: ./main <path_to_json>\n", .{});
        return error.InvalidArgs;
    };

    const file = std.fs.cwd().openFile(path, .{}) catch |err| {
        std.debug.print("Could not open path: {s}\n", .{path});
        return err;
    };
    defer file.close();

    const content = try file.readToEndAlloc(allocator, 1024 * 1024);
    defer allocator.free(content);

    return std.json.parseFromSlice(Data, allocator, content, .{
        .allocate = .alloc_if_needed,
        .parse_numbers = true,
        .duplicate_field_behavior = .use_first,
        .ignore_unknown_fields = false,
    });
}

pub fn main() !void {
    var da = std.heap.DebugAllocator(.{}){};
    const allocator = if (builtin.mode == .Debug)
        da.allocator()
    else
        std.heap.smp_allocator;

    defer _ = da.deinit();

    const parsed = getData(allocator) catch return;
    defer parsed.deinit();
    const data = parsed.value;

    std.debug.print("Decks: {d} | Dealer Shows: {d}\n", .{ data.decks, data.dealer });
    std.debug.print("Player Hand: {any}\n", .{data.p1});

    const p1_stats = solver.Game.calculateHand(data.p1);

    var d_card_arr = [_]u8{data.dealer};
    const d_stats = solver.Game.calculateHand(&d_card_arr);

    const deck = solver.Game.initDeck(data.decks, data.dead, data.p1, data.dealer);

    const can_double = (data.p1.len == 2);

    const result = solver.Game.solve(deck, p1_stats.val, p1_stats.soft_aces, d_stats.val, d_stats.soft_aces, can_double, data.softSeventeen);

    std.debug.print("\n----------------------\n", .{});
    std.debug.print("BEST MOVE: {s}\n", .{@tagName(result.action)});
    std.debug.print("EXP VALUE: {d:.5}\n", .{result.ev});
}
