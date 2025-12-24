const std = @import("std");
const nostrum = @import("nostrum");

pub fn main() !void {
    var gpa_state = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa_state.deinit();
    const gpa = gpa_state.allocator();

    const sqlite = nostrum.sqlite;
    var db = try sqlite.Db.open(gpa, "sqlite/nostrum.db");
    defer db.close();

    // Schema creation if it doesn't exist
    try db.exec(
        \\PRAGMA foreign_keys = ON;
        \\
        \\CREATE TABLE IF NOT EXISTS meta (
        \\  key   TEXT     PRIMARY KEY,
        \\  value INTEGER NOT NULL
        \\);
        \\INSERT OR IGNORE INTO meta(key, value) VALUES ('last_day', 0);
        \\
        \\CREATE TABLE IF NOT EXISTS tasks (
        \\  id             INTEGER PRIMARY KEY,
        \\  name           TEXT NOT NULL,
        \\  category       TEXT NOT NULL CHECK(category IN ('D','W','M','Q','Y')),
        \\  weight_per_day REAL NOT NULL,
        \\  cycle_days     INTEGER NOT NULL CHECK(cycle_days > 0),
        \\  weight         REAL NOT NULL DEFAULT 0,
        \\  enabled        INTEGER NOT NULL DEFAULT 1,
        \\  UNIQUE(category, name)
        \\);
        \\
        \\CREATE VIEW IF NOT EXISTS tasks_daily     AS SELECT * FROM tasks WHERE category='D';
        \\CREATE VIEW IF NOT EXISTS tasks_weekly    AS SELECT * FROM tasks WHERE category='W';
        \\CREATE VIEW IF NOT EXISTS tasks_monthly   AS SELECT * FROM tasks WHERE category='M';
        \\CREATE VIEW IF NOT EXISTS tasks_quarterly AS SELECT * FROM tasks WHERE category='Q';
        \\CREATE VIEW IF NOT EXISTS tasks_yearly    AS SELECT * FROM tasks WHERE category='Y';
    );
    // Imports tasks from tasks/*.txt into SQLite
    try nostrum.importTasksFromTxt(&db, gpa);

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
