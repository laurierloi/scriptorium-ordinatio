

def split(cents, weights):
    """Shares by weight. Leftover cents go to the largest weights first."""
    if cents < 0:
        return [-s for s in split(-cents, weights)]
    whole = sum(weights)
    if whole <= 0 or min(weights) < 0:
        raise ValueError("weights must be zero or more, and not all zero")
    shares = [cents * w // whole for w in weights]
    order = sorted(range(len(weights)), key=lambda i: -weights[i])
    for i in order[: cents - sum(shares)]:
        shares[i] += 1
    return shares
