# Advent of Code (Zig)

Solutions for several years of Advent of Code, sharing one helper module.

## Layout

```
src/
  root.zig              shared helpers, imported by every day as @import("aoc")
  2026/
    day_01.zig          the solution: part 1 and part 2
    day_01/
      input.txt         the puzzle input (shared by both parts)
      example.txt       examples, as many as the puzzle gives
      example_2.txt
```

To add a day, create `src/YYYY/day_NN.zig` (and its `day_NN/` folder) and
bump `days` for that year at the top of `build.zig`.

## Inputs and examples

Each day has one puzzle input, used by both Part One and Part Two, and one or
more examples. They live in the day's folder and are embedded at compile time
by path, relative to the day's `.zig` file:

```zig
const input = @embedFile("day_01/input.txt");

test "part 1 example" {
    try std.testing.expectEqual(142, try part1(@embedFile("day_01/example.txt")));
}

test "part 2 example" {
    try std.testing.expectEqual(281, try part2(@embedFile("day_01/example_2.txt")));
}
```

Each `@embedFile` is a plain `[]const u8` constant, and editing the file
triggers a rebuild. A missing file is only an error if the code being compiled
uses it, so you can write tests against an example before you have the input.

The files must be inside the day's folder: Zig refuses to embed files outside
the module (`embed of file outside package path`), so a top-level `input/`
folder would not work without extra setup in `build.zig`.

## Running a day

```sh
zig build 2026_01               # compile and run
zig build 2026_01 -- extra args # arguments after -- go to the program
```

## Running tests

| Command                  | What it tests                            |
| ------------------------ | ---------------------------------------- |
| `zig build test`         | Everything: `src/root.zig` and every day |
| `zig build test_2026`    | Every day of 2026                        |
| `zig build test_2026_01` | Only 2026 day 01                         |

List all available steps with `zig build -l`.

### No output means success

`zig build` prints nothing when all tests pass. Check the exit code (`0`) or
add `--summary` to see the results:

```sh
zig build test_2026_01 --summary all   # show every step, including cached ones
zig build test_2026_01 --summary new   # show only steps that actually ran
```

```
Build Summary: 3/3 steps succeeded; 2/2 tests passed
test_2026_01 success
+- run test 2 pass (2 total)
   +- compile test debug native
```

### Things to know

- **Results are cached.** If nothing changed, the tests are not run again and
  the summary shows `run test cached`.
- **Failures are printed** with the test name, the expected and actual values,
  and the source line.
- **`std.debug.print` in a passing test** shows its output under a
  `failed command:` line. That label only means the step wrote to stderr; the
  tests still passed (exit code `0`).
