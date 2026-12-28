import unittest

import import_csv
import money


class Money(unittest.TestCase):
    def test_total(self):
        self.assertEqual(money.total([1999, -500]), 1499)
        self.assertEqual(money.total([]), 0)

    def test_show(self):
        self.assertEqual(money.show(1999), "19.99")
        self.assertEqual(money.show(-50), "-0.50")

    def test_parse(self):
        self.assertEqual(money.parse_cents("19.99"), 1999)
        self.assertEqual(money.parse_cents("-0.50"), -50)
        self.assertEqual(money.parse_cents("7"), 700)
        for text in ["", " 5.00", "5.00 ", "19,99", "1.5", "1.239", "1e3", "--5"]:
            with self.assertRaises(ValueError):
                money.parse_cents(text)

    def test_shares_add_up(self):
        for cents in range(-200, 200):
            self.assertEqual(sum(money.split(cents, [4, 1, 2])), cents)

    def test_leftover_cents_go_to_the_largest_weights(self):
        self.assertEqual(money.split(100, [1, 1, 1]), [34, 33, 33])
        self.assertEqual(money.split(10, [1, 4, 2]), [1, 6, 3])

    def test_refunds(self):
        self.assertEqual(money.split(-100, [1, 1, 1]), [-34, -33, -33])

    def test_import(self):
        self.assertEqual(import_csv.read("Bread,19.99\n"), [("Bread", 1999)])
        self.assertEqual(import_csv.read("Refund,-5.00\n"), [("Refund", -500)])
        for line in ["Bread,19,99", "Bread;19,99", "Bread;19.99"]:
            with self.assertRaises(ValueError):
                import_csv.read(line)


if __name__ == "__main__":
    unittest.main()
