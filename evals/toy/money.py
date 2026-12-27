"""Amounts are whole cents, never floats."""


def total(cents):
    return sum(cents)


def show(cents):
    sign = "-" if cents < 0 else ""
    return f"{sign}{abs(cents) // 100}.{abs(cents) % 100:02d}"
