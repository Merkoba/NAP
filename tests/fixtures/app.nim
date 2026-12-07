# Small program driven by tests/tnap.nim
import nap

add_arg(name="verbose", kind="flag", alt="v", help="Talk more")
add_arg(name="q", kind="flag", help="Short-only flag")
add_arg(name="x", kind="value", help="Short-only value")
add_arg(name="o", kind="value", alt="output", help="Short value with long alt")
add_arg(name="name", kind="value", alt="n", multiple=true, values=["a", "b"])
add_arg(name="zoobar", kind="value", value="dflt")
add_arg(name="zoob", kind="value")
add_arg(name="path", kind="argument", required=true)
add_arg(name="dest", kind="argument", value="here")
add_header("App 1.0")

parse_args()

for a in get_args():
  echo a.name, " used=", a.used, " count=", a.count, " value=", a.value,
    (if a.multiple: " values=" & $a.values else: "")
echo "tail=", get_argtail()
