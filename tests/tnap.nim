import std/[unittest, osproc, os, strutils]
import nap/pcre2

const app = currentSourcePath.parentDir / "fixtures" / "app".addFileExt(ExeExt)

proc run(args: varargs[string]): (string, int) =
  var cmd = quoteShell(app)
  for a in args: cmd.add(" " & quoteShell(a))
  execCmdEx(cmd)

proc line(output, name: string): string =
  for l in output.splitLines:
    if l.startsWith(name & " "): return l
  ""

suite "pcre2":
  test "replace":
    check "#hello".replace(re"^#", "") == "hello"
    check "a1b22c".replace(re"\d+", "-") == "a-b-c"
    check "ñandú".replace(re"(.)(.)", "$2$1") == "añdnú"
    check "".replace(re"x", "y") == ""
    check "aaaa".replace(re"a", "bbbbbbbb") == "b".repeat(32)

  test "invalid pattern raises":
    expect RegexError:
      discard re"(unclosed"

suite "parsing":
  setup:
    let src = currentSourcePath.parentDir / "fixtures" / "app.nim"
    once:
      let (o, c) = execCmdEx("nim c --hints:off --path:" &
        quoteShell(currentSourcePath.parentDir.parentDir / "src") & " " & quoteShell(src))
      if c != 0: echo o
      doAssert c == 0

  test "positionals fill arguments in order, extras go to tail":
    let (o, c) = run("p1", "d1", "t1", "t2")
    check c == 0
    check o.line("path").endsWith("value=p1")
    check o.line("dest").endsWith("value=d1")
    check "tail=@[\"t1\", \"t2\"]" in o

  test "short-only value and flag":
    let (o, c) = run("-x=5", "-qq", "p")
    check c == 0
    check o.line("x").endsWith("value=5")
    check "q used=true count=2" in o

  test "short value with long alt":
    let (o, c) = run("--output=f", "p")
    check c == 0
    check o.line("o").endsWith("value=f")

  test "long flag via short alt, combined short flags":
    let (o, c) = run("-vq", "p")
    check c == 0
    check "verbose used=true" in o
    check "q used=true" in o

  test "multiple values replace defaults":
    let (o, c) = run("-n=x", "--name=y", "p")
    check c == 0
    check "values=@[\"x\", \"y\"]" in o

  test "prefix matching":
    let (o, c) = run("--verb", "p")
    check c == 0
    check "verbose used=true" in o

  test "ambiguous prefix is an error":
    let (_, c) = run("--zoo=1", "p")
    check c == 1

  test "options after a lone dash are still parsed":
    let (o, c) = run("-", "--verbose")
    check c == 0
    check o.line("path").endsWith("value=-")
    check "verbose used=true" in o

  test "double dash ends options":
    let (o, c) = run("p", "--", "--verbose", "--help")
    check c == 0
    check o.line("dest").endsWith("value=--verbose")
    check "verbose used=false" in o
    check "tail=@[\"--help\"]" in o

  test "missing required argument fails":
    let (o, c) = run("--verbose")
    check c == 1
    check "'path' argument is required." in o

  test "unknown option fails with suggestion":
    let (o, c) = run("--verbos=1", "p")
    check c == 1

  test "flag given a value fails":
    let (o, c) = run("--verbose=1", "p")
    check c == 1
    check "does not accept a value" in o

  test "repeated single value fails":
    let (o, c) = run("-x=1", "-x=2", "p")
    check c == 1
    check "already used" in o

  test "unknown long form of short-only option fails loudly":
    let (o, c) = run("--x=1", "p")
    check c == 1
    check "not a valid" in o

  test "value without = fails even with a default":
    let (o, c) = run("--zoobar", "p")
    check c == 1
    check "needs a value" in o

  test "repeated value via prefix reports reuse":
    let (o, c) = run("--zoobar=1", "--zoobar=2", "p")
    check c == 1
    check "already used" in o

  test "repeated value via alt reports reuse":
    let (o, c) = run("-o=1", "--output=2", "p")
    check c == 1
    check "already used" in o

  test "--help and --version exit 0":
    check run("--help")[1] == 0
    let (o, c) = run("--version")
    check c == 0
    check "App 1.0" in o
