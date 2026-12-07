# nap

A small, friendly command-line argument parser for [Nim](https://nim-lang.org).

Register your flags, values and positional arguments, call `parse_args()`, and
nap handles the rest: prefix matching, short/long aliases, repeated flags,
multi-value options, typo suggestions and a colorful `--help`.

```text
$ cook --verb -n=Joe --name=Bill pizza oven
$ cook --outpt=menu.txt pizza
'--outpt' is not a valid value flag. Maybe you meant --output value flag ?
```

## Features

- **Flags** (`-v`, `--verbose`), **values** (`-o=file`, `--output=file`) and **positional arguments**
- Short ↔ long **aliases** (`-v` / `--verbose`)
- **Unambiguous prefixes** of long names work (`--verb` → `--verbose`)
- **Combined short flags** and repeat counts (`-vvv` → `count == 3`)
- **Multi-value** options with defaults (`--name=a --name=b`)
- `--` ends option parsing, a lone `-` is treated as a positional (stdin convention)
- Generated `--help` with headers, examples and notes; `--version` prints the headers
- Errors go to **stderr** with **exit code 1**

## Installation

```sh
nimble install nap
```

Requirements:

- Nim **2.0** or newer
- **PCRE2** (`libpcre2-8`) available at runtime. It is loaded dynamically, so
  only the shared library is needed, not headers.

| Platform        | Package                            |
| --------------- | ---------------------------------- |
| Debian / Ubuntu | `libpcre2-8-0`                     |
| Fedora / RHEL   | `pcre2`                            |
| Arch            | `pcre2`                            |
| macOS (Homebrew)| `pcre2`                            |
| NixOS           | `pcre2` (e.g. `nix-shell -p pcre2`) |

## Quick start

```nim
import nap

add_header("Cook")
add_header("Version 1.0.0")

let verbose = add_arg(name="verbose", kind="flag", alt="v", help="Talk more")
let output  = add_arg(name="o", kind="value", alt="output", help="Where to write")
let names   = add_arg(name="name", kind="value", alt="n", multiple=true,
                      values=["guest"], help="Who is eating")
let dish    = add_arg(name="dish", kind="argument", required=true, help="What to cook")
let place   = add_arg(name="place", kind="argument", value="kitchen")

add_example(title="Make a pizza", content="cook -v pizza oven\n#Cooks a pizza in the oven")
add_note("Licensed under the FreeBeer public license")

parse_args()

if verbose.used:
  echo "verbosity: ", verbose.count

echo "cooking ", dish.value, " in the ", place.value
for n in names.values:
  echo "serving ", n

if output.used:
  echo "writing to ", output.value

# Positionals beyond the registered arguments
echo get_argtail()
```

```text
$ cook -vv --output=menu.txt -n=Joe -n=Bill pizza oven extra stuff
verbosity: 2
cooking pizza in the oven
serving Joe
serving Bill
writing to menu.txt
@["extra", "stuff"]
```

## Argument kinds

| Kind         | Syntax on the command line        | Notes                                            |
| ------------ | --------------------------------- | ------------------------------------------------ |
| `"flag"`     | `-v`, `--verbose`, `-vvv`         | No value. Can repeat; see `count`.               |
| `"value"`    | `-o=x`, `--output=x`, `--output:x`| Must be given a value with `=` or `:`.            |
| `"argument"` | `pizza`                           | Filled in registration order.                    |

A name of one character is a short option (`-x`); longer names are long
options (`--xray`). An `alt` gives the other form: a long name takes a
one-character alt and vice versa.

## `add_arg` parameters

| Parameter  | Type              | Description                                                                           |
| ---------- | ----------------- | ------------------------------------------------------------------------------------- |
| `name`     | `string`          | Name without dashes. Its length decides short vs long.                                 |
| `kind`     | `string`          | `"flag"`, `"value"` or `"argument"`.                                                   |
| `required` | `bool`            | For values and arguments: fail if missing.                                             |
| `help`     | `string`          | Text shown in `--help`.                                                                |
| `value`    | `string`          | Default value.                                                                         |
| `alt`      | `string`          | Alternate short/long name for flags and values.                                         |
| `multiple` | `bool`            | Values only: collect every occurrence into `values`.                                    |
| `values`   | `openArray[string]` | Defaults for a `multiple` value. Replaced (not appended to) once the user passes any. |

`add_arg` returns the `NapArg` object (and is `{.discardable.}`), so you can
keep a handle or look it up later with `get_arg`.

### Fields filled in by parsing

| Field    | Description                                                   |
| -------- | ------------------------------------------------------------- |
| `used`   | `true` if the option/argument appeared on the command line.   |
| `value`  | The parsed value (always a string), or the default.           |
| `values` | All values of a `multiple` option.                            |
| `count`  | How many times it appeared (`-vvv` → 3).                      |

### Typed getters

```nim
let n = get_arg("jobs").get_int()     # raises ValueError on bad input
let r = get_arg("ratio").get_float()
let b = get_arg("color").get_bool()   # accepts true/false, yes/no, on/off, 1/0
```

## API

| Proc                         | Description                                                    |
| ---------------------------- | -------------------------------------------------------------- |
| `add_arg(...)`               | Register a flag, value or argument.                            |
| `parse_args(params)`         | Parse `params` (defaults to `commandLineParams()`).             |
| `get_arg(name)`              | Get an argument by name or alt.                                |
| `get_args()`                 | All registered arguments.                                      |
| `get_argtail()`              | Positional arguments left over after filling the registered ones. |
| `add_header(text)`           | Line shown at the top of `--help` and by `--version`.          |
| `add_note(text)`             | Line shown at the bottom of `--help`.                          |
| `add_example(title, content)`| Example for `--help`. Lines starting with `#` render as comments. |
| `print_help()`               | Print the help screen.                                         |
| `print_header()`             | Print the headers.                                             |

## Parsing rules

- `--help` and `--version` are handled before anything else and exit with code 0.
- A long option may be shortened to any **unambiguous prefix**. If a prefix
  matches several options it is rejected (a required option wins over an
  optional one).
- Everything after `--` is positional, including things like `--help`.
- Positionals fill `argument`s in the order they were registered; any extras
  are available through `get_argtail()`.
- On error (unknown option, missing value, missing required argument, flag given
  a value, a single-valued option repeated) nap prints a message to stderr and
  exits with code **1**. Unknown options get a "Maybe you meant…" suggestion.

## Upgrading to 6.0.0

6.0.0 fixes several long-standing parsing bugs, some of which change behavior:

- **Exit codes:** parse errors now exit with **1** (was 0) and print to stderr.
- **Positionals:** they now fill registered arguments one by one, as documented,
  instead of being joined into a single string. Extras go to `get_argtail()` as
  separate items, and the tail no longer repeats the first argument.
- **Values need `=`:** `--name` without `=value` is now an error even when the
  option has a default (before, the default was silently kept).
- **Short-only options:** `-x` options registered without an `alt` now work
  (before, they made the program exit silently).
- **Short value with long alt:** `add_arg(name="o", kind="value", alt="output")`
  is now accepted.
- **Lone `-`:** a lone `-` is a positional and no longer stops option parsing.
- **`--help` after `--`:** it is treated as a positional.
- **`print_help()`:** it no longer exits when no arguments are registered.
- **Requirements:** Nim ≥ 2.0 and PCRE2 (`libpcre2-8`) instead of PCRE1.

## Development

```sh
nimble test          # unit + end-to-end tests (needs libpcre2-8)
./test.sh --help     # run the integration demo program
```

nap uses PCRE2 through a tiny dynamic binding in `src/nap/pcre2.nim`
(`re`, `replace`), replacing Nim's PCRE1-based `std/nre`, which newer
distributions no longer ship.

## License

MIT, see [LICENSE](LICENSE).
