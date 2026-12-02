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

