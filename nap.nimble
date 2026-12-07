# Package

version       = "6.0.0"
author        = "madprops"
description   = "Argument parser"
license       = "MIT"
srcDir        = "src"
installExt    = @["nim"]

# Dependencies

requires "nim >= 2.0.0"

task test, "Run the test suite":
  exec "nim c -r --hints:off tests/tnap.nim"
