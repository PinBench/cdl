# CDL

`.cdl` is the saved-circuit format: what a project's parts and wires are, as
text. One file per circuit, kept in sync with the canvas both ways.

Reference implementation: this package, `pinbench_cdl` — `CdlParser` and
`CdlWriter`, pure Dart, so an editor extension or a converter can read and write
`.cdl` exactly as the app does. Every rule below is what they actually do — if
the two disagree, the code is right and this file is a bug. How the app maps a
document onto its canvas (property spelling, ids for new parts) is
`pinbench_parts`' `lib/cdl/`.

Don't confuse it with [`.pdl`](https://github.com/PinBench/pdl/blob/main/doc/PDL.md): a `.cdl` is one saved *circuit*, a `.pdl`
describes a *kind of part*. This format references parts by type; that one
defines them.

## A complete file

This is `assets/templates/blink/circuit.cdl`, unedited:

```
// Circuit description (.cdl) — kept in sync with the canvas.
// Edit components and wires here or on the canvas; both update together.
Circuit {
    uno := ArduinoUno {
        position: (-208, -176);
    }
    led_red := LED {
        position: (-80, -240);
        color: red;
    }
    Wire {
        from: led_red.anode;
        to: uno.13;
        color: red;
    }
    Wire {
        from: led_red.cathode;
        to: uno.GND_1;
        color: black;
    }
}
```

That is the whole language. Everything below is detail.

---

## Grammar

A Slint-flavoured element syntax. Blocks do not nest — a `Circuit { }` root
containing a flat list of parts and wires.

```
document   ::= "Circuit" "{" element* "}"
element    ::= part | wire
part       ::= id ":=" Type "{" field* "}"
wire       ::= "Wire" "{" field* "}"
field      ::= key ":" value ";"
```

- **`id`** is a document-local identifier — `led_red`, `uno`, `r2`. Wires
  reference parts by it. A part block **without** an `id :=` prefix is skipped:
  nothing can wire to it.
- **`Type`** is a part's display name with spaces and punctuation removed —
  `Arduino Uno` → `ArduinoUno`, `LED` → `LED`. Resolution back to a catalog part
  compares this token, so it is stable as long as the display name is.
- **Comments** are `//` to end of line and `/* … */` across lines. Both are
  stripped before parsing, so a comment may appear anywhere.
- **Whitespace and indentation are not significant.** The generator writes four
  spaces per level; nothing reads them.
- **Unknown fields are kept**, not dropped — see *Properties*.

### Values

| Form | Example | Notes |
| --- | --- | --- |
| number | `-208`, `12.5` | a trailing unit is tolerated and ignored: `-30px`, `90deg` |
| tuple | `(-208, -176)` | `px` allowed on either axis |
| list of tuples | `[(10, 20), (30, 40)]` | separators are flexible |
| port reference | `led_red.anode` | `<part id>.<port id>` |
| bare word | `red`, `HV` | quotes optional; if present they are stripped |

## Part fields

| Field | Meaning | Default |
| --- | --- | --- |
| `position` | `(x, y)` on the canvas, origin at centre, y down | `(0, 0)` |
| `rotation` | degrees, clockwise | `0` |
| `flip` | `H`, `V`, or `HV` | none |
| *anything else* | a component property | — |

`position` also accepts a legacy `(x: <n>, y: <n>)` spelling, and separate `x:`
/ `y:` fields. The generator only ever writes the tuple form.

Only non-default values are written: a part at the origin with no rotation gets
a `position` line and nothing else.

## Wire fields

| Field | Meaning | Default |
| --- | --- | --- |
| `from` | `<part id>.<port id>` | required |
| `to` | `<part id>.<port id>` | required |
| `color` | one of the names below | `green` |
| `bends` | ordered waypoints the wire routes through | none |

A wire missing either endpoint is **dropped silently** — it cannot be drawn. So
is one naming a part id that no block defines.

`bend` (singular) is accepted as the older spelling of `bends`.

### Colour names

`red` `black` `blue` `green` `yellow` `orange` `purple` `white` `grey`

Anything else falls back to `green` rather than failing. These are also the only
names the assistant is told it may use — the list is generated from the same
table, so adding one teaches the assistant about it.

## Properties

Any field on a part block that is not `position`, `rotation` or `flip` is a
component property, and unknown keys pass through untouched.

Two transformations happen at the boundary, and both exist so the file reads
consistently without changing the keys the app uses internally:

- **Case.** Internal keys and values are capitalised because they are used
  verbatim as the properties-panel label and its dropdown options. The `.cdl`
  presents them lowercase: `Color: Red` is written `color: red`, and read back
  capitalised.
- **Units.** A resistance shown as `220 Ω` is written `220`, and `1 kΩ` as `1k`.
  The unit is presentation — the panel shows whatever the user typed and the
  parser reads either form — so the file carries the number.

### What is never written

Runtime state. An LED's `isOn` and `brightness`, a button's `isPressed`, a
servo's angle, a pin's voltage — these share the same properties map as
user-editable values but are transient per-frame simulation output.

Writing them would mean a `.cdl` that changes every frame of a run, flipping a
file the user never edited to "unsaved". The exclusion list is
`ComponentProps.runtimeFlags` in `pinbench_parts`.

## Ids and the round trip

**Ids are preserved.** A part keeps whatever id it was parsed with, so
hand-written names like `led_red` survive editing on the canvas and being written
back out. Only a part with no meaningful id — one freshly dropped from the
palette, carrying an auto-generated key — gets a fresh one.

Generated ids are type-prefixed and numbered: `led1`, `r2`, `button3`. The first
Arduino Uno is `uno`, not `uno1`.

### Two invariants

Both have caused real bugs, and both have named tests.

**The round trip is byte-exact.** `generate(applyToCanvas(parse(text)))` must
reproduce `text` exactly — identical, not equivalent. The app keeps the editor
and the canvas in agreement by regenerating one from the other, so a document
that comes back even slightly different opens with its tab already marked
unsaved, on a file the user never touched.
`test/features/workspace/template_cdl_round_trip_test.dart` runs every shipped
template through it.

**Node keys survive a re-parse.** Resolution derives each part's canvas key from
its document id, never a fresh unique key. The simulation routes frame updates
back to the canvas *by key*; a new key on each parse orphans the live part from
the engine addressing it. The symptom is an LED that stops lighting while the
emulator and the serial output keep running — which looks nothing like a parser
bug. `test/cdl/circuit_parser_key_stability_test.dart` in `pinbench_parts` guards
it.

## Error handling

The format is forgiving by design, because it is edited by hand in a live editor
where every keystroke re-parses.

| Situation | Result |
| --- | --- |
| unparseable document | the canvas keeps its last good state; the error goes to the Problems pane |
| unknown part type | that part is skipped, the rest loads |
| part block with no id | skipped |
| wire with a missing endpoint | dropped |
| unknown colour | `green` |
| unknown property key | kept as-is |

Nothing here throws away the user's text. A `.cdl` that does not parse is left
exactly as typed.

## Writing one by hand

Nothing stops you, and the parser is more tolerant than the generator is tidy.
Two things to know:

- **The file will be rewritten.** Open it in the app and the first canvas sync
  regenerates it in canonical form — your ids survive, but layout, field order
  and units are normalised. The app re-adopts that text as the saved baseline so
  it does not read as an edit you did not make.
- **Ports must exist.** `uno.13` and `led_red.anode` are port ids from the part
  definitions, not free text. A wire to a port that does not exist is dropped.
  The part catalog is the reference — `packages/pinbench_parts`, or a `.pdl` file's
  `PIN` lines for data-driven parts.
