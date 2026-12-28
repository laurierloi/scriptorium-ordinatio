"""Amounts are whole cents, never floats."""

import re


def total(cents):
    return sum(cents)


def show(cents):
    sign = "-" if cents < 0 else ""
    return f"{sign}{abs(cents) // 100}.{abs(cents) % 100:02d}"


def parse_cents(text):
    """Reads the digits as text, so that nothing is rounded. Refuses anything but `7`, `19.99` or `-5.00`."""
    m = re.fullmatch(r"(-?)([0-9]+)(?:\.([0-9]{2}))?", text)
    if not m:
        raise ValueError(f"not an amount: {text!r}")
    cents = int(m[2]) * 100 + int(m[3] or 0)
    return -cents if m[1] else cents


def split(cents, weights):
    """Shares by weight. Leftover cents go to the largest weights first."""
    if cents < 0:
        return [-s for s in split(-cents, weights)]
    whole = sum(weights)
    shares = [cents * w // whole for w in weights]
    order = sorted(range(len(weights)), key=lambda i: -weights[i])
    for i in order[: cents - sum(shares)]:
        shares[i] += 1
    return shares
