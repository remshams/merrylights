"""Read Swift sources without a compiler: blank out comments and strings, and find declarations.

Every script that reads Swift code uses it, so they agree on what is code.
"""

import re

SWIFT_MODIFIERS = (
    "public|internal|open|final|indirect|nonisolated|distributed|package|static|lazy|dynamic|override"
    "|required|convenience|mutating|nonmutating|weak|unowned|class"
)
SWIFT_DECLARATION = re.compile(
    r"^[ \t]*(?P<modifiers>(?:(?:@\w+(?:\([^)\n]*\))?|(?:private|fileprivate|" + SWIFT_MODIFIERS + r")(?:\(\w+\))?)\s+)*)"
    r"(?:class|struct|enum|actor|protocol|typealias|func|let|var)\s+(?P<name>[A-Za-z_]\w*)",
    re.MULTILINE,
)
SWIFT_PRIVATE = re.compile(r"\b(?:private|fileprivate)\b(?!\()")
SWIFT_WORD = re.compile(r"\b[A-Za-z_]\w*\b")
SWIFT_STRING_START = re.compile(r'(#*)(""")|(#*)"')


def line_of(text: str, offset: int) -> int:
    return text.count("\n", 0, offset) + 1


def strip_swift(text: str) -> str:
    """Blank out comments and string contents, keeping lines and columns.

    Block comments nest. Code inside a string interpolation, `\\( ... )`, stays as code.
    Backticks and single quotes are ordinary characters in Swift.
    """
    result = list(text)
    length = len(text)

    def blank(start: int, end: int) -> None:
        for position in range(start, min(end, length)):
            if result[position] != "\n":
                result[position] = " "

    def code(index: int, in_interpolation: bool) -> int:
        """Scan code from index; inside an interpolation, stop after the closing parenthesis."""
        depth = 1 if in_interpolation else 0
        while index < length:
            pair = text[index : index + 2]
            if pair == "//":
                end = text.find("\n", index)
                end = length if end == -1 else end
                blank(index, end)
                index = end
                continue
            if pair == "/*":
                start, nesting = index, 1
                index += 2
                while index < length and nesting:
                    inner = text[index : index + 2]
                    if inner == "/*":
                        nesting += 1
                        index += 2
                    elif inner == "*/":
                        nesting -= 1
                        index += 2
                    else:
                        index += 1
                blank(start, index)
                continue
            char = text[index]
            if char in '#"':
                match = SWIFT_STRING_START.match(text, index)
                if match:
                    hashes = len(match.group(1) if match.group(2) else match.group(3))
                    index = string(match.end(), hashes, match.group(2) is not None)
                    continue
            elif char == "(":
                depth += 1
            elif char == ")" and in_interpolation:
                depth -= 1
                if depth == 0:
                    return index + 1
            index += 1
        return index

    def string(index: int, hashes: int, multiline: bool) -> int:
        """Scan a string body from index and return the index after its closing quote."""
        closing = ('"""' if multiline else '"') + "#" * hashes
        escape = "\\" + "#" * hashes
        start = index
        while index < length:
            if text.startswith(closing, index):
                blank(start, index)
                return index + len(closing)
            if text.startswith(escape, index):
                after = index + len(escape)
                if text.startswith("(", after):
                    blank(start, index)
                    index = code(after + 1, True)
                    start = index
                else:
                    index = after + 1
                continue
            if text[index] == "\n" and not multiline:
                break
            index += 1
        blank(start, index)
        return index

    code(0, False)
    return "".join(result)
