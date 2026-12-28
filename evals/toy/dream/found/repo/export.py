from money import show


def write(rows):
    return "".join(f"{name};{show(cents)}\n" for name, cents in rows)
