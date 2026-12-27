import unittest

import money


class Money(unittest.TestCase):
    def test_total(self):
        self.assertEqual(money.total([1, 2, 3]), 6)
        self.assertEqual(money.total([]), 0)

    def test_show(self):
        self.assertEqual(money.show(1234), "12.34")
        self.assertEqual(money.show(-5), "-0.05")


if __name__ == "__main__":
    unittest.main()
