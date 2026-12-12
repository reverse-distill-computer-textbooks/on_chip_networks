"""Compare constructed paths to an independent directed edge-cut predicate."""
import sys
import unittest
from itertools import product
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "examples" / "python"))
from mesh import link_load, xy_route


def manhattan(a, b):
    return sum(abs(i - j) for i, j in zip(a, b))


def cut_crosses(edge, source, target):
    (ax, ay), (bx, by) = edge
    sx, sy = source
    tx, ty = target
    if ay == by:
        return sy == ay and (sx <= ax < bx <= tx if ax < bx else tx <= bx < ax <= sx)
    return tx == ax and (sy <= ay < by <= ty if ay < by else ty <= by < ay <= sy)


class MeshTests(unittest.TestCase):
    def test_all_small_mesh_paths_and_cut_loads(self):
        for width, height in product(range(1, 5), repeat=2):
            nodes = list(product(range(width), range(height)))
            demands = list(product(nodes, repeat=2))
            edges = [edge for edge in demands if manhattan(*edge) == 1]
            for s, d in demands:
                with self.subTest(width=width, height=height, s=s, d=d):
                    route = xy_route(width, height, s, d)
                    self.assertEqual((route[0], route[-1]), (s, d))
                    self.assertEqual(len(route) - 1, manhattan(s, d))
                    load = link_load(width, height, [(s, d)])
                    self.assertEqual(sum(load.values()), manhattan(s, d))
                    self.assertEqual(set(load), {edge for edge in edges if cut_crosses(edge, s, d)})
            load = link_load(width, height, demands)
            for (ax, ay), (bx, by) in edges:
                if ay == by:
                    k = min(ax, bx) + 1
                    expected = k * (width - k) * height
                else:
                    k = min(ay, by) + 1
                    expected = k * (height - k) * width
                self.assertEqual(load[(ax, ay), (bx, by)], expected)

    def test_scope_and_weight(self):
        with self.assertRaises(ValueError):
            xy_route(0, 2, (0, 0), (0, 0))
        with self.assertRaises(ValueError):
            xy_route(2, 2, (0, 0), (2, 0))
        with self.assertRaises(ValueError):
            link_load(1, 0, [])
        edge = ((0, 0), (1, 0))
        self.assertEqual(link_load(2, 1, [edge, edge])[edge], 2)
