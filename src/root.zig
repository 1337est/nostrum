//! src/root.zig
const std = @import("std");

pub const Category = enum {
    daily,
    weekly,
    monthly,
    quarterly,
    yearly,

    pub fn letter(self: Category) u8 {
        return switch (self) {
            .daily => 'D',
            .weekly => 'W',
            .monthly => 'M',
            .quarterly => 'Q',
            .yearly => 'Y',
        };
    }
};

pub const Task = struct {
    name: []const u8, // owned by allocator
    weight: f32, // first number in "w/d"
    cycle_days: u32, // second number in "w/d"
    category: Category,
};

/// Convert unix seconds (UTC) to "YYYYMMDD" (UTC)
pub fn yyyymmddFromUnixSeconds(buf: *[8]u8, unix_seconds: u64) []const u8 {
    const epoch_seconds = std.time.epoch.EpochSeconds{ .secs = unix_seconds };
    const yd = epoch_seconds.getEpochDay().calculateYearDay();
    const md = yd.calculateMonthDay();

    const year: u16 = yd.year;
    const month: u8 = @as(u8, @intFromEnum(md.month)); // 1..12
    const day: u8 = @as(u8, @intCast(md.day_index + 1)); // 1..31

    // Exactly 8 chars: YYYYMMDD
    _ = std.fmt.bufPrint(buf, "{d:0>4}{d:0>2}{d:0>2}", .{ year, month, day }) catch unreachable;
    return buf[0..8];
}

/// Current date "YYYYMMDD" in UTC
pub fn todayYYYYMMDD(buf: *[8]u8) []const u8 {
    const ts: i64 = std.time.timestamp(); // seconds since 1970-01-01 UTC
    const unix_seconds: u64 = if (ts <= 0) 0 else @as(u64, @intCast(ts));
    return yyyymmddFromUnixSeconds(buf, unix_seconds);
}

fn parseWeightCycle(s: []const u8) !struct { weight: f32, cycle_days: u32 } {
    // expects like "0.33/1" or "1/90"
    var it = std.mem.splitScalar(u8, s, '/');
    const w_str = it.next() orelse return error.BadFormat;
    const d_str = it.next() orelse return error.BadFormat;

    const w = try std.fmt.parseFloat(f32, w_str);
    const d = try std.fmt.parseInt(u32, d_str, 10);
    if (d == 0) return error.BadFormat;

    return .{ .weight = w, .cycle_days = d };
}

fn parseAndAppendLine(
    gpa: std.mem.Allocator,
    category: Category,
    line: []const u8,
    list: *std.ArrayList(Task),
) !void {
    // Expected: "<Name> <weight>/<days>"
    var parts = std.mem.tokenizeAny(u8, line, " \t");
    const name_raw = parts.next() orelse return;
    const iter_raw = parts.next() orelse return;

    const parsed = try parseWeightCycle(iter_raw);

    const name = try gpa.dupe(u8, name_raw);
    errdefer gpa.free(name);

    try list.append(gpa, .{
        .name = name,
        .weight = parsed.weight,
        .cycle_days = parsed.cycle_days,
        .category = category,
    });
}

pub fn loadTasksFromFile(
    gpa: std.mem.Allocator,
    category: Category,
    path: []const u8,
) !std.ArrayList(Task) {
    var list: std.ArrayList(Task) = .empty;

    var file = std.fs.cwd().openFile(path, .{}) catch |e| {
        // TODO: Missing weekly/yearly/etc is OK for now.
        if (e == error.FileNotFound) return list;
        return e;
    };
    defer file.close();

    const data = try file.readToEndAlloc(gpa, 1 << 20);
    defer gpa.free(data);

    var lines = std.mem.splitScalar(u8, data, '\n');

    // Optional header line: "Name iteration/cycle"
    if (lines.next()) |first| {
        const trimmed = std.mem.trim(u8, first, " \t\r");
        if (trimmed.len != 0 and !std.mem.startsWith(u8, trimmed, "Name")) {
            try parseAndAppendLine(gpa, category, trimmed, &list);
        }
    }

    while (lines.next()) |line| {
        const trimmed = std.mem.trim(u8, line, " \t\r");
        if (trimmed.len == 0) continue;
        try parseAndAppendLine(gpa, category, trimmed, &list);
    }

    return list;
}

pub fn freeTasks(gpa: std.mem.Allocator, tasks: *std.ArrayList(Task)) void {
    for (tasks.items) |t| gpa.free(t.name);
    tasks.deinit(gpa);
}

fn taskN(weight: f32, cycle_days: u32) u32 {
    // Matches floor(w / d) using what's in the txt files
    const d = @as(f32, @floatFromInt(cycle_days));
    return @as(u32, @intFromFloat(@floor(weight / d)));
}

pub fn renderTasksFrame(
    gpa: std.mem.Allocator,
    ymd: []const u8,
    all_tasks: []const Task,
) ![]u8 {
    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(gpa);

    const w = out.writer(gpa);

    try w.print("Tasks\n{s}\n\n", .{ymd});

    // precedence: Yearly -> Daily
    const order = [_]Category{ .yearly, .quarterly, .monthly, .weekly, .daily };

    inline for (order) |cat| {
        var any = false;
        for (all_tasks) |t| {
            if (t.category != cat) continue;
            any = true;

            const n = taskN(t.weight, t.cycle_days);

            try w.print(
                "{c}{d} - [ ] {s:<40} YYYYMMDD : YYYYMMDD : yyyymmdd\n",
                .{ cat.letter(), n, t.name },
            );
        }
        if (any) try w.writeByte('\n');
    }

    return out.toOwnedSlice(gpa);
}

pub fn writeJournalFile(ymd: []const u8, content: []const u8) !void {
    // TODO: make sure this is a certain path instead of just cwd
    try std.fs.cwd().makePath("journals");

    var filename_buf: [64]u8 = undefined;
    const path = try std.fmt.bufPrint(&filename_buf, "journals/{s}.md", .{ymd});

    var file = try std.fs.cwd().createFile(path, .{ .truncate = true });
    defer file.close();

    try file.writeAll(content);
}

test "yyyymmddFromUnixSeconds epoch" {
    var buf: [8]u8 = undefined;

    // 1970-01-01
    try std.testing.expectEqualStrings("19700101", yyyymmddFromUnixSeconds(&buf, 0));

    // 1970-12-31 23:59:59 is still 1970-12-31
    try std.testing.expectEqualStrings("19701231", yyyymmddFromUnixSeconds(&buf, 31_535_999));
}
