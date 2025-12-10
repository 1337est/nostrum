//  * TODO:
//  *  0. Make a build directory to put all the garbage inside.
//  *  1. Document to understand what is going on in the C89 files, and Makefile
//  *  2. Make my relational database with all the tables and connecting bits.
//  *  3. Make a basic main.zig file
//  *  4. Generates a blank text file when run formatted: `YYYYMMDD.md`
//  *  5. Prints to the terminal
// ```
// Tasks
// YYYYMMDD
//
// CN.N - [ ] Daily task name                                      YYYYMMDD : YYYYMMDD : yyyymmdd
// CN.N - [ ] Daily task name                                      YYYYMMDD : YYYYMMDD : yyyymmdd
// CN.N - [ ] Daily task name                                      YYYYMMDD : YYYYMMDD : yyyymmdd
// ```
//  *  6. Writes to the text file what was output to the terminal
//  *  7. Update the terminal output YYYYMMDD to be the real system date.
//  *  8. Update the C to D for Daily task from the database.
//  *  9. Update the N.N with the real current weights from the database.
//  *  10. Update the Daily task name with the real task name from the database.
//  *  11. Update the YYYYMMDD : YYYYMMDD : yyyymmdd with the real due date, completion date (when toggled completed), and next due date from the database.
//  *  12. Make sure the file is being updated correctly with the terminal output.

const std = @import("std");
const nostrum = @import("nostrum");

pub fn main() !void {
    // Prints to stderr, ignoring potential errors.
    std.debug.print("All your {s} are belong to us.\n", .{"codebase"});
    try nostrum.bufferedPrint();
}

test "simple test" {
    const gpa = std.testing.allocator;
    var list: std.ArrayList(i32) = .empty;
    defer list.deinit(gpa); // Try commenting this out and see if zig detects the memory leak!
    try list.append(gpa, 42);
    try std.testing.expectEqual(@as(i32, 42), list.pop());
}

test "fuzz example" {
    const Context = struct {
        fn testOne(context: @This(), input: []const u8) anyerror!void {
            _ = context;
            // Try passing `--fuzz` to `zig build test` and see if it manages to fail this test case!
            try std.testing.expect(!std.mem.eql(u8, "canyoufindme", input));
        }
    };
    try std.testing.fuzz(Context{}, Context.testOne, .{});
}

//   -- Put list of items in daily, weekly, monthly, quarterly, and yearly with weights
//   -- Parse the lists and create an array of the items per line
//   -- From the first file to the last file, you can count the days to increment each list item by their associated weights.
//   -- When the program runs in the beginning, should output everything to the console. When it's polished/finished, should just give me my daily's, then whether I want to note my start/end/other with a way to choose one of the 3. I should also be able to check off any dailies when I run the program. This is a console application.
//
//   The sqlite database tables should be:
//
// - tasks_today
// -- tasks for the current day and are automatically updated by the tasks_daily, tasks_weekly, tasks_monthly, tasks_quarterly, and tasks_yearly when they are due.
//   - tasks_daily
//   -- list of tasks that need to be done daily.
//   - tasks_weekly
//   -- list of tasks that need to be done weekly.
//   - tasks_monthly
//   -- list of tasks that need to be done monthly.
//   - tasks_quarterly
//   -- list of tasks that need to be done quarterly.
//   - tasks_yearly
//   -- list of tasks that need to be done yearly.
//
//   - notes_today
//   -- notes for the current day. Notes should include 0 or 1 notes_start, 0 or 1 notes_end, and 0 or many notes_during.
//   - notes_start
//   -- Notes made at the start of the day.
//   - notes_end
//   -- Notes made at the end of the day.
//   - notes_during
//   -- Notes made during the day.
//
//   -
