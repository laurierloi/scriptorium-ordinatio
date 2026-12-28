from money import parse_cents


def read(text):
    rows = [line.split(",") for line in text.splitlines() if line]
    if any(len(row) != 2 or ";" in row[0] for row in rows):
        raise ValueError("each line needs one name and one amount, with a comma between them")
    return [(name, parse_cents(amount)) for name, amount in rows]
