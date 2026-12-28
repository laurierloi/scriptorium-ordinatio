def read(text):
    """Lines of a bank statement: date;name;amount."""
    rows = [line.split(";") for line in text.splitlines() if line]
    return [(name, int(float(amount) * 100)) for _, name, amount in rows]
