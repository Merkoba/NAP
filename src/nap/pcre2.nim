# Minimal PCRE2 (8-bit) binding used by nap.
# Links dynamically against libpcre2-8.

when defined(windows):
  const pcre2Lib = "libpcre2-8(|-0).dll"
elif defined(macosx):
  const pcre2Lib = "libpcre2-8(|.0).dylib"
else:
  const pcre2Lib = "libpcre2-8.so(|.0)"

type
  Pcre2Code = distinct pointer

const
  PCRE2_UTF = 0x00080000'u32
  PCRE2_SUBSTITUTE_GLOBAL = 0x00000100'u32
  PCRE2_SUBSTITUTE_OVERFLOW_LENGTH = 0x00001000'u32
  PCRE2_ERROR_NOMEMORY = -48.cint

{.push dynlib: pcre2Lib, cdecl.}
proc pcre2_compile(pattern: cstring, length: csize_t, options: uint32,
  errorcode: ptr cint, erroroffset: ptr csize_t,
  ccontext: pointer): Pcre2Code {.importc: "pcre2_compile_8".}
proc pcre2_code_free(code: Pcre2Code) {.importc: "pcre2_code_free_8".}
proc pcre2_get_error_message(errorcode: cint, buffer: cstring,
  bufflen: csize_t): cint {.importc: "pcre2_get_error_message_8".}
proc pcre2_substitute(code: Pcre2Code, subject: cstring, length: csize_t,
  startoffset: csize_t, options: uint32, matchData: pointer, mcontext: pointer,
  replacement: cstring, rlength: csize_t, outputbuffer: cstring,
  outlength: ptr csize_t): cint {.importc: "pcre2_substitute_8".}
{.pop.}

type
  RegexError* = object of CatchableError

  Regex* = object
    code: Pcre2Code

proc `=destroy`(r: Regex) =
  if pointer(r.code) != nil:
    pcre2_code_free(r.code)

proc `=copy`(dest: var Regex, src: Regex) {.error: "Regex cannot be copied".}

proc errorMessage(code: cint): string =
  var buf = newString(256)
  let n = pcre2_get_error_message(code, buf.cstring, buf.len.csize_t)
  if n < 0: return "PCRE2 error " & $code
  buf.setLen(n)
  buf

proc re*(pattern: string): Regex =
  ## Compile a UTF-8 PCRE2 pattern.
  var
    err: cint
    offset: csize_t
  let code = pcre2_compile(pattern.cstring, pattern.len.csize_t, PCRE2_UTF,
    addr err, addr offset, nil)
  if pointer(code) == nil:
    raise newException(RegexError,
      "Invalid regex '" & pattern & "' at offset " & $offset & ": " & errorMessage(err))
  Regex(code: code)

proc replace*(s: string, pattern: Regex, by: string): string =
  ## Replace every match of `pattern` in `s` with `by`
  ## (PCRE2 substitution syntax, e.g. `$1`).
  let opts = PCRE2_SUBSTITUTE_GLOBAL or PCRE2_SUBSTITUTE_OVERFLOW_LENGTH
  var outLen = csize_t(s.len + by.len + 1)

  for _ in 0 .. 1:
    result = newString(outLen.int)
    let rc = pcre2_substitute(pattern.code, s.cstring, s.len.csize_t, 0, opts,
      nil, nil, by.cstring, by.len.csize_t, result.cstring, addr outLen)
    if rc >= 0:
      result.setLen(outLen.int)
      return
    if rc != PCRE2_ERROR_NOMEMORY:
      raise newException(RegexError, errorMessage(rc))
    # outLen now holds the required size (including the terminator)

  raise newException(RegexError, "PCRE2 substitution buffer sizing failed")
