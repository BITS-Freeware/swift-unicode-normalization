// Decoders for the tables in the Generated*.swift files.
//
// The generator writes each table as a multi-line string literal, one record
// per line, instead of as a Swift dictionary or array literal. Large typed
// collection literals make the compiler's type checker use many gigabytes of
// memory (enough to kill a CI runner); string literals compile in moments.
// Each table is decoded once, the first time it is used.
//
// Record formats (all numbers are hexadecimal):
//   map:    KEY:V,V,V    (the value list may be empty: "KEY:")
//   pair:   KEY:V        (a single value; KEY may be up to 64 bits)
//   set:    KEY
//   ranges: START-END:V

enum TableDecoding {
    /// Parse the hexadecimal digits in `bytes[range]`.
    static func hex<T: FixedWidthInteger>(_ bytes: [UInt8], _ range: Range<Int>) -> T {
        var value: T = 0
        for i in range {
            let b = bytes[i]
            let digit: UInt8
            switch b {
            case UInt8(ascii: "0")...UInt8(ascii: "9"): digit = b - UInt8(ascii: "0")
            case UInt8(ascii: "A")...UInt8(ascii: "F"): digit = b - UInt8(ascii: "A") + 10
            case UInt8(ascii: "a")...UInt8(ascii: "f"): digit = b - UInt8(ascii: "a") + 10
            default: preconditionFailure("bad hex digit in generated table")
            }
            value = value << 4 | T(digit)
        }
        return value
    }

    /// The non-empty lines of `text`, as byte arrays.
    static func lines(_ text: String) -> [[UInt8]] {
        text.utf8.split(separator: UInt8(ascii: "\n")).map { Array($0) }
    }

    /// Split `line` at the first occurrence of `separator`.
    static func split(_ line: [UInt8], at separator: UInt8) -> (Range<Int>, Range<Int>) {
        guard let i = line.firstIndex(of: separator) else {
            preconditionFailure("missing separator in generated table")
        }
        return (0..<i, (i + 1)..<line.count)
    }

    static func map(_ text: String) -> [UInt32: [UInt32]] {
        var out: [UInt32: [UInt32]] = [:]
        for line in lines(text) {
            let (k, v) = split(line, at: UInt8(ascii: ":"))
            var values: [UInt32] = []
            var start = v.lowerBound
            for i in v where line[i] == UInt8(ascii: ",") {
                values.append(hex(line, start..<i))
                start = i + 1
            }
            if start < v.upperBound { values.append(hex(line, start..<v.upperBound)) }
            out[hex(line, k)] = values
        }
        return out
    }

    static func pairs(_ text: String) -> [UInt64: UInt32] {
        var out: [UInt64: UInt32] = [:]
        for line in lines(text) {
            let (k, v) = split(line, at: UInt8(ascii: ":"))
            out[hex(line, k)] = hex(line, v)
        }
        return out
    }

    static func set(_ text: String) -> Set<UInt32> {
        Set(lines(text).map { hex($0, 0..<$0.count) })
    }

    static func ranges(_ text: String) -> [(UInt32, UInt32, UInt8)] {
        lines(text).map { line in
            let (r, v) = split(line, at: UInt8(ascii: ":"))
            let (a, b) = split(Array(line[r]), at: UInt8(ascii: "-"))
            let head = Array(line[r])
            return (hex(head, a), hex(head, b), hex(line, v))
        }
    }

    static func cccRanges(_ text: String) -> [CCCEntry] {
        ranges(text).map { CCCEntry(start: $0.0, end: $0.1, value: $0.2) }
    }
}
