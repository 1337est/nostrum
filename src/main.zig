//  * TODO:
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
    var gpa_state = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa_state.deinit();
    const gpa = gpa_state.allocator();

    // Compute today's date once (UTC)
    var date_buf: [8]u8 = undefined;
    const ymd = nostrum.todayYYYYMMDD(&date_buf);

    var daily = try nostrum.loadTasksFromFile(gpa, .daily, "tasks/daily.txt");
    defer nostrum.freeTasks(gpa, &daily);

    var weekly = try nostrum.loadTasksFromFile(gpa, .weekly, "tasks/weekly.txt");
    defer nostrum.freeTasks(gpa, &weekly);

    var monthly = try nostrum.loadTasksFromFile(gpa, .monthly, "tasks/monthly.txt");
    defer nostrum.freeTasks(gpa, &monthly);

    var quarterly = try nostrum.loadTasksFromFile(gpa, .quarterly, "tasks/quarterly.txt");
    defer nostrum.freeTasks(gpa, &quarterly);

    var yearly = try nostrum.loadTasksFromFile(gpa, .yearly, "tasks/yearly.txt");
    defer nostrum.freeTasks(gpa, &yearly);

    const total =
        daily.items.len +
        weekly.items.len +
        monthly.items.len +
        quarterly.items.len +
        yearly.items.len;

    var all = try gpa.alloc(nostrum.Task, total);
    defer gpa.free(all);

    var i: usize = 0;
    for (yearly.items) |t| {
        all[i] = t;
        i += 1;
    }
    for (quarterly.items) |t| {
        all[i] = t;
        i += 1;
    }
    for (monthly.items) |t| {
        all[i] = t;
        i += 1;
    }
    for (weekly.items) |t| {
        all[i] = t;
        i += 1;
    }
    for (daily.items) |t| {
        all[i] = t;
        i += 1;
    }

    const frame = try nostrum.renderTasksFrame(gpa, ymd, all);
    defer gpa.free(frame);

    var stdout_buf: [64 * 1024]u8 = undefined;
    var stdout_writer = std.fs.File.stdout().writer(&stdout_buf);
    const stdout = &stdout_writer.interface;

    try stdout.writeAll(frame);
    try stdout.flush();

    try nostrum.writeJournalFile(ymd, frame);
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
