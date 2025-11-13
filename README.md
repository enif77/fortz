# Fortz

A Forth inspired programming language written in Zig.

## How to run

```zig
zig build run -- examples/hello.fz
```

## Syntax

The same as the Forth is.

## Implemented words

None so far...

## Runtime

Fortz has a stack of up to N 32bit integers. It is addresed by the stack-pointer (SP)
which is growing from N - 1 to 0. It also serves as a heap of N 32bit integers.

Note: The stack can overwrite your heap contents, if you push too many values to it!
